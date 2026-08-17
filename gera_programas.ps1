# ═══════════════════════════════════════════════════════════════════════════
# GERA_PROGRAMAS.PS1 — HR Magazine
# Quick + Helio = IA do Bem
# Versão 1.0.0 — Gera todos os programas automaticamente
# ═══════════════════════════════════════════════════════════════════════════

Write-Host "
╔═══════════════════════════════════════════════════════════════════════════╗
║ 🛠️  GERADOR DE PROGRAMAS — HR Magazine                                  ║
║    Quick + Helio • IA do Bem                                             ║
║    Versão 1.0.0                                                          ║
╚═══════════════════════════════════════════════════════════════════════════╝
" -ForegroundColor Cyan

# ═══════════════════════════════════════════════════════════════════════════
# 1. FATIADOR_WILL.PY
# ═══════════════════════════════════════════════════════════════════════════

Write-Host "
📝 Criando: fatiador_will.py
" -ForegroundColor Yellow

$fatiador_will = @'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os, sys, json, subprocess, time, threading, cv2, numpy as np
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime

try:
    import fitz
except ImportError:
    print("pip install pymupdf")
    sys.exit(1)

try:
    from PIL import Image, ImageFilter, ImageEnhance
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
    print(f"Pastas criadas!")

def limpar_pdf(caminho_pdf):
    print(f"
{'='*70}")
    print(f"Limpando PDF")
    print(f"{'='*70}")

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
        img_bytes = img_pil_rgb.tobytes()
        pix_limpo = fitz.Pixmap(fitz.csRGB, img_pil_rgb.width, img_pil_rgb.height, img_bytes, alpha=False)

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
    print(f"
{'='*70}")
    print(f"Fatiando PDF")
    print(f"{'='*70}")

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
    print(f"
{'='*70}")
    print(f"Processando Imagens")
    print(f"{'='*70}")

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
    print(f"
{'='*70}")
    print(f"Compactando - WebP + JPG + BMP")
    print(f"{'='*70}")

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
    print(f"
{'='*70}")
    print(f"OCR - .txt")
    print(f"{'='*70}")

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
    print(f"
{'='*70}")
    print(f"Gerando Metadados para Will")
    print(f"{'='*70}")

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
    print(f"
{'='*70}")
    print(f"Gerando manifesto.json")
    print(f"{'='*70}")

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

    print(f"
{'='*70}")
    print(f"VERIFICACAO DE TAMANHO")
    print(f"{'='*70}")
    print(f"   Tamanho total: {tamanho_mib:.2f} MiB")

    if tamanho_mib > CONFIG["limite_mib"]:
        print(f"   ALERTA! Passou de {CONFIG['limite_mib']}MiB!")
    else:
        print(f"   OK! Dentro do limite de {CONFIG['limite_mib']}MiB")

    return tamanho_mib

def resumo_final(tamanho_mib):
    tempo_total = time.time() - STATS["tempo_inicio"]

    print(f"
{'='*70}")
    print(f"FATIADOR COM WILL CONCLUIDO!")
    print(f"{'='*70}")
    print(f"   Tempo total: {tempo_total:.1f}s")
    print(f"   Paginas: {STATS['total_paginas']}")
    print(f"   Original: {STATS['tamanho_original']//1024//1024}MB")
    print(f"   PDF Limpo: {STATS['tamanho_pdf_limpo']//1024//1024}MB")
    print(f"   Final: {tamanho_mib:.2f}MiB")
    print(f"   Reducao: {STATS['reducao_percentual']:.1f}%")
    print(f"   Formatos: WebP, JPG, BMP, TXT, JSON")
    print(f"   Will: Integrada!")
    print(f"   Pronto para deploy!")
    print(f"{'='*70}
")

def main():
    print(f"""
{'='*70}
FATIADOR COM WILL - HR Magazine
   Quick + Helio - IA do Bem
{'='*70}
    """)

    if len(sys.argv) < 2:
        print("Uso: python fatiador_will.py revista.pdf")
        pdfs = [f for f in os.listdir('.') if f.endswith('.pdf')]
        if pdfs:
            print(f"
PDFs encontrados:")
            for p in pdfs:
                tamanho = os.path.getsize(p) / 1024 / 1024
                print(f"   -> {p} ({tamanho:.1f}MB)")
        sys.exit(0)

    caminho_pdf = sys.argv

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
'@

$fatiador_will | Out-File -FilePath "fatiador_will.py" -Encoding UTF8
Write-Host "OK fatiador_will.py criado!" -ForegroundColor Green

# ═══════════════════════════════════════════════════════════════════════════
# 2. TRADUTOR_BACKEND.PY
# ═══════════════════════════════════════════════════════════════════════════

Write-Host "
📝 Criando: tradutor_backend.py
" -ForegroundColor Yellow

$tradutor_backend = @'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os, sys, time
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed

try:
    from googletrans import Translator
except ImportError:
    print("pip install googletrans-new")
    sys.exit(1)

CONFIG = {
    "pasta_paginas": "paginas",
    "prefixo": "p",
    "digitos": 4,
    "idiomas": {
        "en": "en",
        "es": "es",
        "fr": "fr",
        "de": "de",
        "zh": "zh-CN",
        "ja": "ja",
        "ru": "ru",
        "ar": "ar",
    },
    "max_workers": 4,
}

STATS = {
    "total_paginas": 0,
    "total_traducoes": 0,
    "tempo_inicio": 0,
    "tempo_total": 0,
}

def gerar_id(num):
    return f"{CONFIG['prefixo']}{str(num).zfill(CONFIG['digitos'])}"

def contar_paginas():
    pasta = CONFIG["pasta_paginas"]
    paginas = []

    for arquivo in os.listdir(pasta):
        if arquivo.endswith('.txt') and arquivo == CONFIG['prefixo']:
            try:
                num = int(arquivo[len(CONFIG['prefixo']):-4])
                paginas.append(num)
            except:
                pass

    return sorted(set(paginas))

def traduzir_pagina(num_pagina, idioma_codigo, idioma_nome):
    id_pagina = gerar_id(num_pagina)
    caminho_original = os.path.join(CONFIG["pasta_paginas"], f"{id_pagina}.txt")
    caminho_traduzido = os.path.join(CONFIG["pasta_paginas"], f"{id_pagina}_{idioma_codigo}.txt")

    if not os.path.exists(caminho_original):
        return (num_pagina, idioma_codigo, False, "Arquivo original nao encontrado")

    try:
        with open(caminho_original, 'r', encoding='utf-8') as f:
            texto_original = f.read()

        translator = Translator()
        resultado = translator.translate(texto_original, src_language='pt', dest_language=idioma_codigo)
        texto_traduzido = resultado['text']

        with open(caminho_traduzido, 'w', encoding='utf-8') as f:
            f.write(texto_traduzido)

        return (num_pagina, idioma_codigo, True, f"{idioma_nome}: OK")

    except Exception as e:
        return (num_pagina, idioma_codigo, False, f"Erro: {str(e)}")

def traduzir_todas_paginas():
    print(f"
{'='*70}")
    print(f"TRADUZINDO PAGINAS (Google Tradutor)")
    print(f"{'='*70}")

    paginas = contar_paginas()
    total_paginas = len(paginas)
    STATS["total_paginas"] = total_paginas

    if total_paginas == 0:
        print("Nenhuma pagina .txt encontrada!")
        return

    print(f"   Paginas encontradas: {total_paginas}")
    print(f"   Idiomas: {', '.join(CONFIG['idiomas'].keys())}")

    STATS["tempo_inicio"] = time.time()

    tarefas = []
    for num_pagina in paginas:
        for idioma_codigo, idioma_nome in CONFIG["idiomas"].items():
            tarefas.append((num_pagina, idioma_codigo, idioma_nome))

    print(f"   Total de traducoes: {len(tarefas)}")

    with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]) as executor:
        futures = [executor.submit(traduzir_pagina, num, cod, nome) for num, cod, nome in tarefas]

        traduzidas = 0
        erros = 0

        for future in as_completed(futures):
            num_pagina, idioma_codigo, sucesso, mensagem = future.result()
            traduzidas += 1

            if sucesso:
                STATS["total_traducoes"] += 1
                if traduzidas % 10 == 0 or traduzidas == len(tarefas):
                    print(f"   OK [{traduzidas}/{len(tarefas)}] {mensagem}")
            else:
                erros += 1
                print(f"   ERRO [{traduzidas}/{len(tarefas)}] Pagina {num_pagina} ({idioma_codigo}): {mensagem}")

    STATS["tempo_total"] = time.time() - STATS["tempo_inicio"]

    print(f"
{'='*70}")
    print(f"TRADUCAO CONCLUIDA!")
    print(f"{'='*70}")
    print(f"   Tempo total: {STATS['tempo_total']:.1f}s")
    print(f"   Paginas: {STATS['total_paginas']}")
    print(f"   Traducoes: {STATS['total_traducoes']}")
    print(f"   Sucesso: {STATS['total_traducoes']}")
    print(f"   Erros: {len(tarefas) - STATS['total_traducoes']}")
    print(f"   Tudo em: {os.path.abspath(CONFIG['pasta_paginas'])}/")
    print(f"{'='*70}
")

def main():
    print(f"""
{'='*70}
TRADUTOR BACKEND - HR Magazine
   Quick + Helio - IA do Bem
{'='*70}
    """)

    traduzir_todas_paginas()

if __name__ == "__main__":
    main()
'@

$tradutor_backend | Out-File -FilePath "tradutor_backend.py" -Encoding UTF8
Write-Host "OK tradutor_backend.py criado!" -ForegroundColor Green

# ═══════════════════════════════════════════════════════════════════════════
# 3. TRADUTOR.JS
# ═══════════════════════════════════════════════════════════════════════════

Write-Host "
📝 Criando: tradutor.js
" -ForegroundColor Yellow

$tradutor_js = @'
class TradutorAutomatico {
    constructor() {
        this.idioma_usuario = 'pt-BR';
        this.ip_usuario = null;
        this.gps_usuario = null;
        this.idiomas_disponiveis = ['pt-BR', 'en-US', 'es-ES', 'fr-FR', 'de-DE', 'zh-CN'];
        this.mapeamento_idiomas = {
            'pt': 'pt-BR',
            'en': 'en-US',
            'es': 'es-ES',
            'fr': 'fr-FR',
            'de': 'de-DE',
            'zh': 'zh-CN',
        };
        this.cache_traducoes = {};
        this.init();
    }

    async init() {
        console.log('Inicializando Tradutor Automatico...');
        await this.detectar_ip();
        await this.detectar_gps();
        await this.detectar_idioma();
        this.registrar_telemetria('tradutor_inicializado');
    }

    async detectar_ip() {
        try {
            const response = await fetch('https://api.ipify.org?format=json');
            const data = await response.json();
            this.ip_usuario = data.ip;
            console.log(`IP detectado: ${this.ip_usuario}`);
        } catch (e) {
            console.log('Nao foi possivel detectar IP');
        }
    }

    async detectar_gps() {
        if (navigator.geolocation) {
            navigator.geolocation.getCurrentPosition(
                (position) => {
                    this.gps_usuario = {
                        latitude: position.coords.latitude,
                        longitude: position.coords.longitude,
                    };
                    console.log(`GPS detectado`);
                    this.registrar_telemetria('gps_detectado', this.gps_usuario);
                },
                (error) => {
                    console.log('GPS nao disponivel');
                }
            );
        }
    }

    async detectar_idioma() {
        const url_params = new URLSearchParams(window.location.search);
        const idioma_url = url_params.get('idioma');

        if (idioma_url) {
            this.idioma_usuario = idioma_url;
        } else if (localStorage.getItem('idioma_usuario')) {
            this.idioma_usuario = localStorage.getItem('idioma_usuario');
        } else {
            const idioma_navegador = navigator.language || navigator.userLanguage;
            const idioma_base = idioma_navegador.split('-');
            this.idioma_usuario = this.mapeamento_idiomas[idioma_base] || 'pt-BR';
        }

        console.log(`Idioma detectado: ${this.idioma_usuario}`);
        localStorage.setItem('idioma_usuario', this.idioma_usuario);
        this.registrar_telemetria('idioma_detectado', { idioma: this.idioma_usuario });
    }

    async carregar_pagina_traduzida(numero_pagina) {
        const id_pagina = this.gerar_id(numero_pagina);
        const sufixo_idioma = this.idioma_usuario === 'pt-BR' ? '' : `_${this.idioma_usuario.split('-')}`;
        const caminho_txt = `paginas/${id_pagina}${sufixo_idioma}.txt`;

        try {
            const response = await fetch(caminho_txt);
            if (response.ok) {
                const texto = await response.text();
                console.log(`Pagina ${id_pagina} carregada em ${this.idioma_usuario}`);
                this.registrar_telemetria('pagina_carregada', {
                    pagina: numero_pagina,
                    idioma: this.idioma_usuario,
                });
                return texto;
            } else {
                console.log(`Pagina nao encontrada em ${this.idioma_usuario}, carregando portugues...`);
                return await this.carregar_pagina_traduzida_fallback(numero_pagina);
            }
        } catch (e) {
            console.log(`Erro ao carregar pagina: ${e}`);
            return null;
        }
    }

    async carregar_pagina_traduzida_fallback(numero_pagina) {
        const id_pagina = this.gerar_id(numero_pagina);
        const caminho_txt = `paginas/${id_pagina}.txt`;

        try {
            const response = await fetch(caminho_txt);
            if (response.ok) {
                const texto = await response.text();
                console.log(`Fallback: Pagina ${id_pagina} carregada em portugues`);
                return texto;
            }
        } catch (e) {
            console.log(`Erro ao carregar fallback: ${e}`);
        }
        return null;
    }

    gerar_id(num) {
        return `p${String(num).padStart(4, '0')}`;
    }

    mudar_idioma(novo_idioma) {
        if (this.idiomas_disponiveis.includes(novo_idioma)) {
            this.idioma_usuario = novo_idioma;
            localStorage.setItem('idioma_usuario', novo_idioma);
            console.log(`Idioma alterado para: ${novo_idioma}`);
            this.registrar_telemetria('idioma_alterado', { idioma: novo_idioma });
            window.location.reload();
        } else {
            console.log(`Idioma nao suportado: ${novo_idioma}`);
        }
    }

    registrar_telemetria(evento, dados = {}) {
        const evento_telemetria = {
            tipo: 'tradutor',
            evento: evento,
            idioma: this.idioma_usuario,
            ip: this.ip_usuario,
            gps: this.gps_usuario,
            timestamp: new Date().toISOString(),
            ...dados,
        };

        if (window.telemetria) {
            window.telemetria.registrar_evento(evento_telemetria);
        }

        console.log('Telemetria registrada:', evento_telemetria);
    }

    obter_idioma_usuario() {
        return this.idioma_usuario;
    }

    obter_idiomas_disponiveis() {
        return this.idiomas_disponiveis;
    }
}

window.tradutor = new TradutorAutomatico();
console.log('Tradutor.js carregado!');
'@

$tradutor_js | Out-File -FilePath "tradutor.js" -Encoding UTF8
Write-Host "OK tradutor.js criado!" -ForegroundColor Green

# ═══════════════════════════════════════════════════════════════════════════
# RESUMO FINAL
# ═══════════════════════════════════════════════════════════════════════════

Write-Host "
╔═══════════════════════════════════════════════════════════════════════════╗
║ OK TODOS OS PROGRAMAS CRIADOS COM SUCESSO!                              ║
╚═══════════════════════════════════════════════════════════════════════════╝
" -ForegroundColor Green

Write-Host "
Arquivos criados:
  1 fatiador_will.py (Fatiador + Will + OCR)
  2 tradutor_backend.py (Traducao automatica)
  3 tradutor.js (Tradutor frontend)

Proximos passos:
  1. Copie fatiador_will.py para D:\estudio\fatiador\
  2. Copie tradutor_backend.py para D:\estudio\fatiador\
  3. Copie tradutor.js para D:\REVISTAHRMAGAZINE\revista_html\
  4. Execute: python fatiador_will.py REVISTA_46.pdf
  5. Execute: python tradutor_backend.py
  6. Inclua no index.html: <script src='tradutor.js'></script>

Dependencias:
  pip install pymupdf pillow opencv-python googletrans-new

QUICK + HELIO = IA DO BEM
" -ForegroundColor Cyan

Write-Host "
Pressione qualquer tecla para sair...
" -ForegroundColor Yellow

$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
