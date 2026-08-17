
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os
import sys
import json
import subprocess
import time
import threading
import cv2
import numpy as np
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime

try:
    import fitz
except ImportError:
    print("pip install pymupdf")
    sys.exit(1)

try:
    from PIL import Image
except ImportError:
    print("pip install pillow")
    sys.exit(1)

try:
    import cv2
except ImportError:
    print("pip install opencv-python")
    sys.exit(1)

CONFIG = {
    "pasta_saida": "paginas",
    "pasta_pdf_limpo": "pdf_limpo",
    "prefixo": "p",
    "digitos": 4,
    "dpi": 300,
    "largura_max": 2000,
    "qualidade_webp": 95,
    "qualidade_jpg": 95,
    "metodo_webp": 6,
    "max_workers": 4,
    "tesseract_cmd": "tesseract",
    "idioma_ocr": "por+eng",
    "limite_mib": 5,
}

STATS = {
    "total_paginas": 0,
    "tempo_inicio": 0,
    "tamanho_original": 0,
    "tamanho_pdf_limpo": 0,
    "tamanho_final": 0,
    "reducao_percentual": 0,
}

def gerar_id(num):
    return f"{CONFIG['prefixo']}{str(num).zfill(CONFIG['digitos'])}"

def criar_pastas():
    os.makedirs(CONFIG["pasta_saida"], exist_ok=True)
    os.makedirs(CONFIG["pasta_pdf_limpo"], exist_ok=True)
    print("OK Pastas criadas!")

def limpar_pdf(caminho_pdf):
    print("\n" + "="*70)
    print("Limpando PDF")
    print("="*70)

    inicio = time.time()
    doc = fitz.open(caminho_pdf)
    total = len(doc)
    STATS["total_paginas"] = total

    print(f"   Paginas: {total}")

    doc_limpo = fitz.open()

    for i, page in enumerate(doc):
        num = i + 1

        zoom = CONFIG["dpi"] / 72
        mat = fitz.Matrix(zoom, zoom)
        pix = page.get_pixmap(matrix=mat)

        img_array = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)

        if len(img_array.shape) == 3:
            img_gray = cv2.cvtColor(img_array, cv2.COLOR_RGB2GRAY)
        else:
            img_gray = img_array

        img_gray = cv2.bilateralFilter(img_gray, 9, 75, 75)
        kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
        img_gray = cv2.morphologyEx(img_gray, cv2.MORPH_CLOSE, kernel)
        clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
        img_gray = clahe.apply(img_gray)
        img_gray = cv2.adaptiveThreshold(img_gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 11, 2)

        img_limpa = Image.fromarray(img_gray)
        img_pil_rgb = img_limpa.convert('RGB')

        pix_limpo = fitz.Pixmap(fitz.csRGB, img_pil_rgb.width, img_pil_rgb.height, img_pil_rgb.tobytes())

        page_limpa = doc_limpo.new_page(width=pix_limpo.width, height=pix_limpo.height)
        page_limpa.insert_image(page_limpa.rect, pixmap=pix_limpo)

        if (num % 10 == 0 or num == total):
            print(f"   OK [{num}/{total}]")

    caminho_pdf_limpo = os.path.join(CONFIG["pasta_pdf_limpo"], "revista_limpa.pdf")
    doc_limpo.save(caminho_pdf_limpo)
    doc_limpo.close()
    doc.close()

    tamanho_original = os.path.getsize(caminho_pdf)
    tamanho_limpo = os.path.getsize(caminho_pdf_limpo)
    reducao = (1 - tamanho_limpo / tamanho_original) * 100

    STATS["tamanho_original"] = tamanho_original
    STATS["tamanho_pdf_limpo"] = tamanho_limpo

    print(f"   {tamanho_original//1024//1024}MB -> {tamanho_limpo//1024//1024}MB (reducao {reducao:.1f}%)")

    return caminho_pdf_limpo

def fatiar_pdf(caminho_pdf):
    print("\n" + "="*70)
    print("Fatiando PDF")
    print("="*70)

    doc = fitz.open(caminho_pdf)
    total = len(doc)

    imagens = []
    for i, page in enumerate(doc):
        num = i + 1
        id_pagina = gerar_id(num)
        caminho_png = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.png")

        zoom = CONFIG["dpi"] / 72
        mat = fitz.Matrix(zoom, zoom)
        pix = page.get_pixmap(matrix=mat)
        pix.save(caminho_png)

        imagens.append(caminho_png)

        if num % 10 == 0 or num == total:
            print(f"   OK [{num}/{total}]")

    doc.close()
    return imagens, total

def processar_imagens(imagens):
    print("\n" + "="*70)
    print("Processando Imagens")
    print("="*70)

    def processar_uma(args):
        i, caminho = args
        num = i + 1
        try:
            img = Image.open(caminho)
            if img.width > CONFIG["largura_max"]:
                ratio = CONFIG["largura_max"] / img.width
                nova_altura = int(img.height * ratio)
                img = img.resize((CONFIG["largura_max"], nova_altura), Image.LANCZOS)
            img.save(caminho, optimize=True)
            return (num, len(imagens), None)
        except Exception as e:
            return (num, len(imagens), str(e))

    with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]) as executor:
        futures = [executor.submit(processar_uma, (i, caminho)) for i, caminho in enumerate(imagens)]
        processadas = 0
        for future in as_completed(futures):
            num, total, erro = future.result()
            processadas += 1
            if processadas % 10 == 0 or processadas == total:
                print(f"   OK [{num}/{total}]")

def compactar_formatos(imagens):
    print("\n" + "="*70)
    print("Compactando - WebP + JPG + BMP")
    print("="*70)

    total_original = 0
    total_compactado = 0
    lock = threading.Lock()

    def compactar_uma(args):
        nonlocal total_original, total_compactado
        i, caminho = args
        num = i + 1
        id_pagina = gerar_id(num)

        try:
            img = Image.open(caminho)
            tam_original = os.path.getsize(caminho)

            caminho_webp = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.webp")
            img.save(caminho_webp, "WEBP", quality=CONFIG["qualidade_webp"], method=CONFIG["metodo_webp"])

            caminho_jpg = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.jpg")
            if img.mode == 'RGBA':
                img = img.convert('RGB')
            img.save(caminho_jpg, "JPEG", quality=CONFIG["qualidade_jpg"], optimize=True)

            caminho_bmp = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.bmp")
            img.save(caminho_bmp, "BMP")

            tam_webp = os.path.getsize(caminho_webp)

            with lock:
                total_original += tam_original
                total_compactado += tam_webp

            return (num, len(imagens), None)

        except Exception as e:
            return (num, len(imagens), str(e))

    with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]) as executor:
        futures = [executor.submit(compactar_uma, (i, caminho)) for i, caminho in enumerate(imagens)]
        compactadas = 0
        for future in as_completed(futures):
            num, total, erro = future.result()
            compactadas += 1
            if compactadas % 10 == 0 or compactadas == total:
                print(f"   OK [{num}/{total}]")

    STATS["tamanho_final"] = total_compactado
    STATS["reducao_percentual"] = (1 - total_compactado / total_original) * 100 if total_original > 0 else 0

    print(f"   {total_original//1024//1024}MB -> {total_compactado//1024//1024}MB (reducao {STATS['reducao_percentual']:.1f}%)")

def executar_ocr(total):
    print("\n" + "="*70)
    print("OCR - .txt")
    print("="*70)

    for num in range(1, total + 1):
        id_pagina = gerar_id(num)
        caminho_img = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.webp")

        if not os.path.exists(caminho_img):
            caminho_img = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.jpg")

        if not os.path.exists(caminho_img):
            continue

        try:
            caminho_txt = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.txt")
            cmd = [
                CONFIG["tesseract_cmd"],
                caminho_img,
                caminho_txt.replace('.txt', ''),
                "-l", CONFIG["idioma_ocr"],
                "--psm", "6"
            ]

            subprocess.run(cmd, capture_output=True, text=True, timeout=30)

            if (num % 10 == 0 or num == total):
                print(f"   OK [{num}/{total}]")

        except Exception as e:
            pass

def gerar_metadados_will(total):
    print("\n" + "="*70)
    print("Gerando Metadados para Will")
    print("="*70)

    for num in range(1, total + 1):
        id_pagina = gerar_id(num)

        tipo = "conteudo"
        if num == 1:
            tipo = "capa"
        elif num == 2:
            tipo = "indice"
        elif num == total:
            tipo = "contracapa"

        metadados = {
            "num": num,
            "id": id_pagina,
            "tipo": tipo,
            "link_will": f"http://www.editorahr.com.br/will?pagina={num}",
            "idiomas": ["pt-BR", "en-US"],
            "vlibras": True,
            "tts": True,
            "ocr": True,
            "timestamp": datetime.now().isoformat(),
        }

        caminho_json = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.json")
        with open(caminho_json, 'w', encoding='utf-8') as f:
            json.dump(metadados, f, ensure_ascii=False, indent=2)

        if (num % 10 == 0 or num == total):
            print(f"   OK [{num}/{total}]")

def gerar_manifesto(total):
    print("\n" + "="*70)
    print("Gerando manifesto.json")
    print("="*70)

    paginas = []
    for num in range(1, total + 1):
        id_pagina = gerar_id(num)

        tipo = "conteudo"
        if num == 1:
            tipo = "capa"
        elif num == 2:
            tipo = "indice"
        elif num == total:
            tipo = "contracapa"

        pagina = {
            "num": num,
            "id": id_pagina,
            "tipo": tipo,
            "link_will": f"http://www.editorahr.com.br/will?pagina={num}",
        }
        paginas.append(pagina)

    manifesto = {
        "revista": "HR Magazine - IA do Bem",
        "edicao": 45,
        "mes": "Agosto",
        "ano": 2026,
        "direcao": "Comendador Dom Helio Reis",
        "ia": "Will - IA do Bem",
        "totalPaginas": total,
        "pasta": f"{CONFIG['pasta_saida']}/",
        "prefixo": CONFIG["prefixo"],
        "digitos": CONFIG["digitos"],
        "formatos": ["webp", "jpg", "bmp", "txt", "json"],
        "qualidade": "maxima",
        "limpeza": "sim",
        "will_integrada": "sim",
        "vlibras": "sim",
        "tts": "sim",
        "dataGeracao": datetime.now().isoformat(),
        "paginas": paginas
    }

    with open("manifesto.json", "w", encoding="utf-8") as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=2)

    print(f"   OK manifesto.json gerado")

def limpar_png():
    pasta = CONFIG["pasta_saida"]
    removidos = 0
    for f in os.listdir(pasta):
        if f.endswith('.png'):
            os.remove(os.path.join(pasta, f))
            removidos += 1
    if removidos:
        print(f"   {removidos} PNGs removidos")

def verificar_limite_5mib():
    pasta = CONFIG["pasta_saida"]
    tamanho_total = sum(os.path.getsize(os.path.join(pasta, f)) for f in os.listdir(pasta))
    tamanho_mib = tamanho_total / 1024 / 1024

    print("\n" + "="*70)
    print("VERIFICACAO DE TAMANHO")
    print("="*70)
    print(f"   Tamanho total: {tamanho_mib:.2f} MiB")

    if tamanho_mib > CONFIG["limite_mib"]:
        print(f"   ALERTA! Passou de {CONFIG['limite_mib']}MiB!")
    else:
        print(f"   OK! Dentro do limite de {CONFIG['limite_mib']}MiB")

    return tamanho_mib

def resumo_final(tamanho_mib):
    tempo_total = time.time() - STATS["tempo_inicio"]

    print("\n" + "="*70)
    print("FATIADOR COM WILL CONCLUIDO!")
    print("="*70)
    print(f"   Tempo total: {tempo_total:.1f}s")
    print(f"   Paginas: {STATS['total_paginas']}")
    print(f"   Original: {STATS['tamanho_original']//1024//1024}MB")
    print(f"   PDF Limpo: {STATS['tamanho_pdf_limpo']//1024//1024}MB")
    print(f"   Final: {tamanho_mib:.2f}MiB")
    print(f"   Reducao: {STATS['reducao_percentual']:.1f}%")
    print(f"   Formatos: WebP, JPG, BMP, TXT, JSON")
    print(f"   Will: Integrada!")
    print(f"   Pronto para deploy!")
    print("="*70 + "\n")

def main():
    print("""
================================================================================
FATIADOR COM WILL - HR Magazine
   Quick + Helio - IA do Bem
================================================================================
    """)

    if len(sys.argv) < 2:
        print("Uso: python fatiador_will.py revista.pdf")
        pdfs = [f for f in os.listdir('.') if f.endswith('.pdf')]
        if pdfs:
            print("\nPDFs encontrados:")
            for p in pdfs:
                tamanho = os.path.getsize(p) / 1024 / 1024
                print(f"   -> {p} ({tamanho:.1f}MB)")
        sys.exit(0)

    caminho_pdf = sys.argv[1]

    if not os.path.exists(caminho_pdf):
        print(f"Arquivo nao encontrado: {caminho_pdf}")
        sys.exit(1)

    STATS["tempo_inicio"] = time.time()
    criar_pastas()

    caminho_pdf_limpo = limpar_pdf(caminho_pdf)
    imagens, total = fatiar_pdf(caminho_pdf_limpo)
    processar_imagens(imagens)
    compactar_formatos(imagens)
    executar_ocr(total)
    gerar_metadados_will(total)
    gerar_manifesto(total)
    limpar_png()
    tamanho_mib = verificar_limite_5mib()
    resumo_final(tamanho_mib)

if __name__ == "__main__":
    main()

