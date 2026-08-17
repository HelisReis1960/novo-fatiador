@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo.
echo ╔═══════════════════════════════════════════════════════════════════════════╗
echo ║ 🛠️  GERADOR DE PROGRAMAS - HR Magazine                                  ║
echo ║    Quick + Helio • IA do Bem                                             ║
echo ║    Versão 1.0.0                                                          ║
echo ╚═══════════════════════════════════════════════════════════════════════════╝
echo.

REM ═══════════════════════════════════════════════════════════════════════════
REM 1. FATIADOR_WILL.PY
REM ═══════════════════════════════════════════════════════════════════════════

echo 📝 Criando: fatiador_will.py
echo.

(
echo #!/usr/bin/env python3
echo # -*- coding: utf-8 -*-
echo.
echo import os, sys, json, subprocess, time, threading, cv2, numpy as np
echo from pathlib import Path
echo from concurrent.futures import ThreadPoolExecutor, as_completed
echo from datetime import datetime
echo.
echo try:
echo     import fitz
echo except ImportError:
echo     print("pip install pymupdf"^)
echo     sys.exit(1^)
echo.
echo try:
echo     from PIL import Image, ImageFilter, ImageEnhance
echo except ImportError:
echo     print("pip install pillow"^)
echo     sys.exit(1^)
echo.
echo try:
echo     import cv2
echo except ImportError:
echo     print("pip install opencv-python"^)
echo     sys.exit(1^)
echo.
echo CONFIG = {
echo     "pasta_saida": "paginas",
echo     "pasta_pdf_limpo": "pdf_limpo",
echo     "prefixo": "p",
echo     "digitos": 4,
echo     "dpi": 300,
echo     "largura_max": 2000,
echo     "qualidade_webp": 95,
echo     "qualidade_jpg": 95,
echo     "metodo_webp": 6,
echo     "max_workers": 4,
echo     "tesseract_cmd": "tesseract",
echo     "idioma_ocr": "por+eng",
echo     "limite_mib": 5,
echo }
echo.
echo STATS = {
echo     "total_paginas": 0,
echo     "tempo_inicio": 0,
echo     "tamanho_original": 0,
echo     "tamanho_pdf_limpo": 0,
echo     "tamanho_final": 0,
echo     "reducao_percentual": 0,
echo }
echo.
echo def gerar_id(num^):
echo     return f"{CONFIG['prefixo']}{str(num^).zfill(CONFIG['digitos'])}"
echo.
echo def criar_pastas(^):
echo     os.makedirs(CONFIG["pasta_saida"], exist_ok=True^)
echo     os.makedirs(CONFIG["pasta_pdf_limpo"], exist_ok=True^)
echo     print(f"Pastas criadas!"^)
echo.
echo def limpar_pdf(caminho_pdf^):
echo     print(f"
{'='*70}"^)
echo     print(f"Limpendo PDF"^)
echo     print(f"{'='*70}"^)
echo.
echo     inicio = time.time(^)
echo     doc = fitz.open(caminho_pdf^)
echo     total = len(doc^)
echo     STATS["total_paginas"] = total
echo.
echo     print(f"   Paginas: {total}"^)
echo.
echo     doc_limpo = fitz.open(^)
echo.
echo     for i, page in enumerate(doc^):
echo         num = i + 1
echo.
echo         zoom = CONFIG["dpi"] / 72
echo         mat = fitz.Matrix(zoom, zoom^)
echo         pix = page.get_pixmap(matrix=mat^)
echo.
echo         img_array = np.frombuffer(pix.samples, dtype=np.uint8^).reshape(pix.height, pix.width, pix.n^)
echo.
echo         if len(img_array.shape^) == 3:
echo             img_gray = cv2.cvtColor(img_array, cv2.COLOR_RGB2GRAY^)
echo         else:
echo             img_gray = img_array
echo.
echo         img_gray = cv2.bilateralFilter(img_gray, 9, 75, 75^)
echo         kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3^)^)
echo         img_gray = cv2.morphologyEx(img_gray, cv2.MORPH_CLOSE, kernel^)
echo         clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8^)^)
echo         img_gray = clahe.apply(img_gray^)
echo         img_gray = cv2.adaptiveThreshold(img_gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 11, 2^)
echo.
echo         img_limpa = Image.fromarray(img_gray^)
echo         img_pil_rgb = img_limpa.convert('RGB'^)
echo         img_bytes = img_pil_rgb.tobytes(^)
echo         pix_limpo = fitz.Pixmap(fitz.csRGB, img_pil_rgb.width, img_pil_rgb.height, img_bytes, alpha=False^)
echo.
echo         page_limpa = doc_limpo.new_page(width=pix_limpo.width, height=pix_limpo.height^)
echo         page_limpa.insert_image(page_limpa.rect, pixmap=pix_limpo^)
echo.
echo         if (num %% 10 == 0 or num == total^):
echo             print(f"   OK [{num}/{total}]"^)
echo.
echo     caminho_pdf_limpo = os.path.join(CONFIG["pasta_pdf_limpo"], "revista_limpa.pdf"^)
echo     doc_limpo.save(caminho_pdf_limpo^)
echo     doc_limpo.close(^)
echo     doc.close(^)
echo.
echo     tamanho_original = os.path.getsize(caminho_pdf^)
echo     tamanho_limpo = os.path.getsize(caminho_pdf_limpo^)
echo     reducao = (1 - tamanho_limpo / tamanho_original^) * 100
echo.
echo     STATS["tamanho_original"] = tamanho_original
echo     STATS["tamanho_pdf_limpo"] = tamanho_limpo
echo.
echo     print(f"   {tamanho_original//1024//1024}MB -^> {tamanho_limpo//1024//1024}MB (reducao {reducao:.1f}%%)"^)
echo.
echo     return caminho_pdf_limpo
echo.
echo def fatiar_pdf(caminho_pdf^):
echo     print(f"
{'='*70}"^)
echo     print(f"Fatiando PDF"^)
echo     print(f"{'='*70}"^)
echo.
echo     doc = fitz.open(caminho_pdf^)
echo     total = len(doc^)
echo.
echo     imagens = []
echo     for i, page in enumerate(doc^):
echo         num = i + 1
echo         id_pagina = gerar_id(num^)
echo         caminho_png = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.png"^)
echo.
echo         zoom = CONFIG["dpi"] / 72
echo         mat = fitz.Matrix(zoom, zoom^)
echo         pix = page.get_pixmap(matrix=mat^)
echo         pix.save(caminho_png^)
echo.
echo         imagens.append(caminho_png^)
echo.
echo         if num %% 10 == 0 or num == total:
echo             print(f"   OK [{num}/{total}]"^)
echo.
echo     doc.close(^)
echo     return imagens, total
echo.
echo def processar_imagens(imagens^):
echo     print(f"
{'='*70}"^)
echo     print(f"Processando Imagens"^)
echo     print(f"{'='*70}"^)
echo.
echo     def processar_uma(args^):
echo         i, caminho = args
echo         num = i + 1
echo         try:
echo             img = Image.open(caminho^)
echo             if img.width ^> CONFIG["largura_max"]:
echo                 ratio = CONFIG["largura_max"] / img.width
echo                 nova_altura = int(img.height * ratio^)
echo                 img = img.resize((CONFIG["largura_max"], nova_altura^), Image.LANCZOS^)
echo             img.save(caminho, optimize=True^)
echo             return (num, len(imagens^), None^)
echo         except Exception as e:
echo             return (num, len(imagens^), str(e^)^)
echo.
echo     with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]^) as executor:
echo         futures = [executor.submit(processar_uma, (i, caminho^)^) for i, caminho in enumerate(imagens^)]
echo         processadas = 0
echo         for future in as_completed(futures^):
echo             num, total, erro = future.result(^)
echo             processadas += 1
echo             if processadas %% 10 == 0 or processadas == total:
echo                 print(f"   OK [{num}/{total}]"^)
echo.
echo def compactar_formatos(imagens^):
echo     print(f"
{'='*70}"^)
echo     print(f"Compactando - WebP + JPG + BMP"^)
echo     print(f"{'='*70}"^)
echo.
echo     total_original = 0
echo     total_compactado = 0
echo     lock = threading.Lock(^)
echo.
echo     def compactar_uma(args^):
echo         nonlocal total_original, total_compactado
echo         i, caminho = args
echo         num = i + 1
echo         id_pagina = gerar_id(num^)
echo.
echo         try:
echo             img = Image.open(caminho^)
echo             tam_original = os.path.getsize(caminho^)
echo.
echo             caminho_webp = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.webp"^)
echo             img.save(caminho_webp, "WEBP", quality=CONFIG["qualidade_webp"], method=CONFIG["metodo_webp"]^)
echo.
echo             caminho_jpg = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.jpg"^)
echo             if img.mode == 'RGBA':
echo                 img = img.convert('RGB'^)
echo             img.save(caminho_jpg, "JPEG", quality=CONFIG["qualidade_jpg"], optimize=True^)
echo.
echo             caminho_bmp = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.bmp"^)
echo             img.save(caminho_bmp, "BMP"^)
echo.
echo             tam_webp = os.path.getsize(caminho_webp^)
echo.
echo             with lock:
echo                 total_original += tam_original
echo                 total_compactado += tam_webp
echo.
echo             return (num, len(imagens^), None^)
echo.
echo         except Exception as e:
echo             return (num, len(imagens^), str(e^)^)
echo.
echo     with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]^) as executor:
echo         futures = [executor.submit(compactar_uma, (i, caminho^)^) for i, caminho in enumerate(imagens^)]
echo         compactadas = 0
echo         for future in as_completed(futures^):
echo             num, total, erro = future.result(^)
echo             compactadas += 1
echo             if compactadas %% 10 == 0 or compactadas == total:
echo                 print(f"   OK [{num}/{total}]"^)
echo.
echo     STATS["tamanho_final"] = total_compactado
echo     STATS["reducao_percentual"] = (1 - total_compactado / total_original^) * 100 if total_original ^> 0 else 0
echo.
echo     print(f"   {total_original//1024//1024}MB -^> {total_compactado//1024//1024}MB (reducao {STATS['reducao_percentual']:.1f}%%)"^)
echo.
echo def executar_ocr(total^):
echo     print(f"
{'='*70}"^)
echo     print(f"OCR - .txt"^)
echo     print(f"{'='*70}"^)
echo.
echo     for num in range(1, total + 1^):
echo         id_pagina = gerar_id(num^)
echo         caminho_img = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.webp"^)
echo.
echo         if not os.path.exists(caminho_img^):
echo             caminho_img = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.jpg"^)
echo.
echo         if not os.path.exists(caminho_img^):
echo             continue
echo.
echo         try:
echo             caminho_txt = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.txt"^)
echo             cmd = [
echo                 CONFIG["tesseract_cmd"],
echo                 caminho_img,
echo                 caminho_txt.replace('.txt', ''^),
echo                 "-l", CONFIG["idioma_ocr"],
echo                 "--psm", "6"
echo             ]
echo.
echo             subprocess.run(cmd, capture_output=True, text=True, timeout=30^)
echo.
echo             if (num %% 10 == 0 or num == total^):
echo                 print(f"   OK [{num}/{total}]"^)
echo.
echo         except Exception as e:
echo             pass
echo.
echo def gerar_metadados_will(total^):
echo     print(f"
{'='*70}"^)
echo     print(f"Gerando Metadados para Will"^)
echo     print(f"{'='*70}"^)
echo.
echo     for num in range(1, total + 1^):
echo         id_pagina = gerar_id(num^)
echo.
echo         tipo = "conteudo"
echo         if num == 1:
echo             tipo = "capa"
echo         elif num == 2:
echo             tipo = "indice"
echo         elif num == total:
echo             tipo = "contracapa"
echo.
echo         metadados = {
echo             "num": num,
echo             "id": id_pagina,
echo             "tipo": tipo,
echo             "link_will": f"http://www.editorahr.com.br/will?pagina={num}",
echo             "idiomas": ["pt-BR", "en-US"],
echo             "vlibras": True,
echo             "tts": True,
echo             "ocr": True,
echo             "timestamp": datetime.now(^).isoformat(^),
echo         }
echo.
echo         caminho_json = os.path.join(CONFIG["pasta_saida"], f"{id_pagina}.json"^)
echo         with open(caminho_json, 'w', encoding='utf-8'^) as f:
echo             json.dump(metadados, f, ensure_ascii=False, indent=2^)
echo.
echo         if (num %% 10 == 0 or num == total^):
echo             print(f"   OK [{num}/{total}]"^)
echo.
echo def gerar_manifesto(total^):
echo     print(f"
{'='*70}"^)
echo     print(f"Gerando manifesto.json"^)
echo     print(f"{'='*70}"^)
echo.
echo     paginas = []
echo     for num in range(1, total + 1^):
echo         id_pagina = gerar_id(num^)
echo.
echo         tipo = "conteudo"
echo         if num == 1:
echo             tipo = "capa"
echo         elif num == 2:
echo             tipo = "indice"
echo         elif num == total:
echo             tipo = "contracapa"
echo.
echo         pagina = {
echo             "num": num,
echo             "id": id_pagina,
echo             "tipo": tipo,
echo             "link_will": f"http://www.editorahr.com.br/will?pagina={num}",
echo         }
echo         paginas.append(pagina^)
echo.
echo     manifesto = {
echo         "revista": "HR Magazine - IA do Bem",
echo         "edicao": 45,
echo         "mes": "Agosto",
echo         "ano": 2026,
echo         "direcao": "Comendador Dom Helio Reis",
echo         "ia": "Will - IA do Bem",
echo         "totalPaginas": total,
echo         "pasta": f"{CONFIG['pasta_saida']}/",
echo         "prefixo": CONFIG["prefixo"],
echo         "digitos": CONFIG["digitos"],
echo         "formatos": ["webp", "jpg", "bmp", "txt", "json"],
echo         "qualidade": "maxima",
echo         "limpeza": "sim",
echo         "will_integrada": "sim",
echo         "vlibras": "sim",
echo         "tts": "sim",
echo         "dataGeracao": datetime.now(^).isoformat(^),
echo         "paginas": paginas
echo     }
echo.
echo     with open("manifesto.json", "w", encoding="utf-8"^) as f:
echo         json.dump(manifesto, f, ensure_ascii=False, indent=2^)
echo.
echo     print(f"   OK manifesto.json gerado"^)
echo.
echo def limpar_png(^):
echo     pasta = CONFIG["pasta_saida"]
echo     removidos = 0
echo     for f in os.listdir(pasta^):
echo         if f.endswith('.png'^):
echo             os.remove(os.path.join(pasta, f^)^)
echo             removidos += 1
echo     if removidos:
echo         print(f"   {removidos} PNGs removidos"^)
echo.
echo def verificar_limite_5mib(^):
echo     pasta = CONFIG["pasta_saida"]
echo     tamanho_total = sum(os.path.getsize(os.path.join(pasta, f^)^) for f in os.listdir(pasta^)^)
echo     tamanho_mib = tamanho_total / 1024 / 1024
echo.
echo     print(f"
{'='*70}"^)
echo     print(f"VERIFICACAO DE TAMANHO"^)
echo     print(f"{'='*70}"^)
echo     print(f"   Tamanho total: {tamanho_mib:.2f} MiB"^)
echo.
echo     if tamanho_mib ^> CONFIG["limite_mib"]:
echo         print(f"   ALERTA! Passou de {CONFIG['limite_mib']}MiB!"^)
echo     else:
echo         print(f"   OK! Dentro do limite de {CONFIG['limite_mib']}MiB"^)
echo.
echo     return tamanho_mib
echo.
echo def resumo_final(tamanho_mib^):
echo     tempo_total = time.time(^) - STATS["tempo_inicio"]
echo.
echo     print(f"
{'='*70}"^)
echo     print(f"FATIADOR COM WILL CONCLUIDO!"^)
echo     print(f"{'='*70}"^)
echo     print(f"   Tempo total: {tempo_total:.1f}s"^)
echo     print(f"   Paginas: {STATS['total_paginas']}"^)
echo     print(f"   Original: {STATS['tamanho_original']//1024//1024}MB"^)
echo     print(f"   PDF Limpo: {STATS['tamanho_pdf_limpo']//1024//1024}MB"^)
echo     print(f"   Final: {tamanho_mib:.2f}MiB"^)
echo     print(f"   Reducao: {STATS['reducao_percentual']:.1f}%%"^)
echo     print(f"   Formatos: WebP, JPG, BMP, TXT, JSON"^)
echo     print(f"   Will: Integrada!"^)
echo     print(f"   Pronto para deploy!"^)
echo     print(f"{'='*70}
"^)
echo.
echo def main(^):
echo     print(f"""
echo {'='*70}
echo FATIADOR COM WILL - HR Magazine
echo    Quick + Helio - IA do Bem
echo {'='*70}
echo     """^)
echo.
echo     if len(sys.argv^) ^< 2:
echo         print("Uso: python fatiador_will.py revista.pdf"^)
echo         pdfs = [f for f in os.listdir('.'^ ) if f.endswith('.pdf'^)]
echo         if pdfs:
echo             print(f"
echo PDFs encontrados:"^)
echo             for p in pdfs:
echo                 tamanho = os.path.getsize(p^) / 1024 / 1024
echo                 print(f"   -^> {p} ({tamanho:.1f}MB"^)
echo         sys.exit(0^)
echo.
echo     caminho_pdf = sys.argv
echo.
echo     if not os.path.exists(caminho_pdf^):
echo         print(f"Arquivo nao encontrado: {caminho_pdf}"^)
echo         sys.exit(1^)
echo.
echo     STATS["tempo_inicio"] = time.time(^)
echo     criar_pastas(^)
echo.
echo     caminho_pdf_limpo = limpar_pdf(caminho_pdf^)
echo     imagens, total = fatiar_pdf(caminho_pdf_limpo^)
echo     processar_imagens(imagens^)
echo     compactar_formatos(imagens^)
echo     executar_ocr(total^)
echo     gerar_metadados_will(total^)
echo     gerar_manifesto(total^)
echo     limpar_png(^)
echo     tamanho_mib = verificar_limite_5mib(^)
echo     resumo_final(tamanho_mib^)
echo.
echo if __name__ == "__main__":
echo     main(^)
) > fatiador_will.py

echo OK fatiador_will.py criado!
echo.

REM ═══════════════════════════════════════════════════════════════════════════
REM 2. TRADUTOR_BACKEND.PY
REM ═══════════════════════════════════════════════════════════════════════════

echo 📝 Criando: tradutor_backend.py
echo.

(
echo #!/usr/bin/env python3
echo # -*- coding: utf-8 -*-
echo.
echo import os, sys, time
echo from pathlib import Path
echo from concurrent.futures import ThreadPoolExecutor, as_completed
echo.
echo try:
echo     from googletrans import Translator
echo except ImportError:
echo     print("pip install googletrans-new"^)
echo     sys.exit(1^)
echo.
echo CONFIG = {
echo     "pasta_paginas": "paginas",
echo     "prefixo": "p",
echo     "digitos": 4,
echo     "idiomas": {
echo         "en": "en",
echo         "es": "es",
echo         "fr": "fr",
echo         "de": "de",
echo         "zh": "zh-CN",
echo         "ja": "ja",
echo         "ru": "ru",
echo         "ar": "ar",
echo     },
echo     "max_workers": 4,
echo }
echo.
echo STATS = {
echo     "total_paginas": 0,
echo     "total_traducoes": 0,
echo     "tempo_inicio": 0,
echo     "tempo_total": 0,
echo }
echo.
echo def gerar_id(num^):
echo     return f"{CONFIG['prefixo']}{str(num^).zfill(CONFIG['digitos'])}"
echo.
echo def contar_paginas(^):
echo     pasta = CONFIG["pasta_paginas"]
echo     paginas = []
echo.
echo     for arquivo in os.listdir(pasta^):
echo         if arquivo.endswith('.txt'^) and arquivo == CONFIG['prefixo']:
echo             try:
echo                 num = int(arquivo[len(CONFIG['prefixo']):-4]^)
echo                 paginas.append(num^)
echo             except:
echo                 pass
echo.
echo     return sorted(set(paginas^)^)
echo.
echo def traduzir_pagina(num_pagina, idioma_codigo, idioma_nome^):
echo     id_pagina = gerar_id(num_pagina^)
echo     caminho_original = os.path.join(CONFIG["pasta_paginas"], f"{id_pagina}.txt"^)
echo     caminho_traduzido = os.path.join(CONFIG["pasta_paginas"], f"{id_pagina}_{idioma_codigo}.txt"^)
echo.
echo     if not os.path.exists(caminho_original^):
echo         return (num_pagina, idioma_codigo, False, "Arquivo original nao encontrado"^)
echo.
echo     try:
echo         with open(caminho_original, 'r', encoding='utf-8'^) as f:
echo             texto_original = f.read(^)
echo.
echo         translator = Translator(^)
echo         resultado = translator.translate(texto_original, src_language='pt', dest_language=idioma_codigo^)
echo         texto_traduzido = resultado['text']
echo.
echo         with open(caminho_traduzido, 'w', encoding='utf-8'^) as f:
echo             f.write(texto_traduzido^)
echo.
echo         return (num_pagina, idioma_codigo, True, f"{idioma_nome}: OK"^)
echo.
echo     except Exception as e:
echo         return (num_pagina, idioma_codigo, False, f"Erro: {str(e^)}"^)
echo.
echo def traduzir_todas_paginas(^):
echo     print(f"
{'='*70}"^)
echo     print(f"TRADUZINDO PAGINAS (Google Tradutor)"^)
echo     print(f"{'='*70}"^)
echo.
echo     paginas = contar_paginas(^)
echo     total_paginas = len(paginas^)
echo     STATS["total_paginas"] = total_paginas
echo.
echo     if total_paginas == 0:
echo         print("Nenhuma pagina .txt encontrada!"^)
echo         return
echo.
echo     print(f"   Paginas encontradas: {total_paginas}"^)
echo     print(f"   Idiomas: {', '.join(CONFIG['idiomas'].keys(^)^)}"^)
echo.
echo     STATS["tempo_inicio"] = time.time(^)
echo.
echo     tarefas = []
echo     for num_pagina in paginas:
echo         for idioma_codigo, idioma_nome in CONFIG["idiomas"].items(^):
echo             tarefas.append((num_pagina, idioma_codigo, idioma_nome^)^)
echo.
echo     print(f"   Total de traducoes: {len(tarefas^)}"^)
echo.
echo     with ThreadPoolExecutor(max_workers=CONFIG["max_workers"]^) as executor:
echo         futures = [executor.submit(traduzir_pagina, num, cod, nome^) for num, cod, nome in tarefas]
echo.
echo         traduzidas = 0
echo         erros = 0
echo.
echo         for future in as_completed(futures^):
echo             num_pagina, idioma_codigo, sucesso, mensagem = future.result(^)
echo             traduzidas += 1
echo.
echo             if sucesso:
echo                 STATS["total_traducoes"] += 1
echo                 if traduzidas %% 10 == 0 or traduzidas == len(tarefas^):
echo                     print(f"   OK [{traduzidas}/{len(tarefas^)}] {mensagem}"^)
echo             else:
echo                 erros += 1
echo                 print(f"   ERRO [{traduzidas}/{len(tarefas^)}] Pagina {num_pagina} ({idioma_codigo^)^): {mensagem}"^)
echo.
echo     STATS["tempo_total"] = time.time(^) - STATS["tempo_inicio"]
echo.
echo     print(f"
{'='*70}"^)
echo     print(f"TRADUCAO CONCLUIDA!"^)
echo     print(f"{'='*70}"^)
echo     print(f"   Tempo total: {STATS['tempo_total']:.1f}s"^)
echo     print(f"   Paginas: {STATS['total_paginas']}"^)
echo     print(f"   Traducoes: {STATS['total_traducoes']}"^)
echo     print(f"   Sucesso: {STATS['total_traducoes']}"^)
echo     print(f"   Erros: {len(tarefas^) - STATS['total_traducoes']}"^)
echo     print(f"   Tudo em: {os.path.abspath(CONFIG['pasta_paginas']^)}/")
echo     print(f"{'='*70}
"^)
echo.
echo def main(^):
echo     print(f"""
echo {'='*70}
echo TRADUTOR BACKEND - HR Magazine
echo    Quick + Helio - IA do Bem
echo {'='*70}
echo     """^)
echo.
echo     traduzir_todas_paginas(^)
echo.
echo if __name__ == "__main__":
echo     main(^)
) > tradutor_backend.py

echo OK tradutor_backend.py criado!
echo.

REM ═══════════════════════════════════════════════════════════════════════════
REM 3. TRADUTOR.JS
REM ═══════════════════════════════════════════════════════════════════════════

echo 📝 Criando: tradutor.js
echo.

(
echo class TradutorAutomatico {
echo     constructor(^) {
echo         this.idioma_usuario = 'pt-BR';
echo         this.ip_usuario = null;
echo         this.gps_usuario = null;
echo         this.idiomas_disponiveis = ['pt-BR', 'en-US', 'es-ES', 'fr-FR', 'de-DE', 'zh-CN'];
echo         this.mapeamento_idiomas = {
echo             'pt': 'pt-BR',
echo             'en': 'en-US',
echo             'es': 'es-ES',
echo             'fr': 'fr-FR',
echo             'de': 'de-DE',
echo             'zh': 'zh-CN',
echo         };
echo         this.cache_traducoes = {};
echo         this.init(^);
echo     }
echo.
echo     async init(^) {
echo         console.log('Inicializando Tradutor Automatico...'^ );
echo         await this.detectar_ip(^);
echo         await this.detectar_gps(^);
echo         await this.detectar_idioma(^);
echo         this.registrar_telemetria('tradutor_inicializado'^);
echo     }
echo.
echo     async detectar_ip(^) {
echo         try {
echo             const response = await fetch('https://api.ipify.org?format=json'^);
echo             const data = await response.json(^);
echo             this.ip_usuario = data.ip;
echo             console.log(`IP detectado: ${this.ip_usuario}`^);
echo         } catch (e^) {
echo             console.log('Nao foi possivel detectar IP'^);
echo         }
echo     }
echo.
echo     async detectar_gps(^) {
echo         if (navigator.geolocation^) {
echo             navigator.geolocation.getCurrentPosition(
echo                 (position^) =^> {
echo                     this.gps_usuario = {
echo                         latitude: position.coords.latitude,
echo                         longitude: position.coords.longitude,
echo                     };
echo                     console.log(`GPS detectado`^);
echo                     this.registrar_telemetria('gps_detectado', this.gps_usuario^);
echo                 },
echo                 (error^) =^> {
echo                     console.log('GPS nao disponivel'^);
echo                 }
echo             ^);
echo         }
echo     }
echo.
echo     async detectar_idioma(^) {
echo         const url_params = new URLSearchParams(window.location.search^);
echo         const idioma_url = url_params.get('idioma'^);
echo.
echo         if (idioma_url^) {
echo             this.idioma_usuario = idioma_url;
echo         } else if (localStorage.getItem('idioma_usuario'^)^) {
echo             this.idioma_usuario = localStorage.getItem('idioma_usuario'^);
echo         } else {
echo             const idioma_navegador = navigator.language ^|^| navigator.userLanguage;
echo             const idioma_base = idioma_navegador.split('-'^);
echo             this.idioma_usuario = this.mapeamento_idiomas[idioma_base] ^|^| 'pt-BR';
echo         }
echo.
echo         console.log(`Idioma detectado: ${this.idioma_usuario}`^);
echo         localStorage.setItem('idioma_usuario', this.idioma_usuario^);
echo         this.registrar_telemetria('idioma_detectado', { idioma: this.idioma_usuario }^);
echo     }
echo.
echo     async carregar_pagina_traduzida(numero_pagina^) {
echo         const id_pagina = this.gerar_id(numero_pagina^);
echo         const sufixo_idioma = this.idioma_usuario === 'pt-BR' ? '' : `_${this.idioma_usuario.split('-'^)}`;
echo         const caminho_txt = `paginas/${id_pagina}${sufixo_idioma}.txt`;
echo.
echo         try {
echo             const response = await fetch(caminho_txt^);
echo             if (response.ok^) {
echo                 const texto = await response.text(^);
echo                 console.log(`Pagina ${id_pagina} carregada em ${this.idioma_usuario}`^);
echo                 this.registrar_telemetria('pagina_carregada', {
echo                     pagina: numero_pagina,
echo                     idioma: this.idioma_usuario,
echo                 }^);
echo                 return texto;
echo             } else {
echo                 console.log(`Pagina nao encontrada em ${this.idioma_usuario}, carregando portugues...`^);
echo                 return await this.carregar_pagina_traduzida_fallback(numero_pagina^);
echo             }
echo         } catch (e^) {
echo             console.log(`Erro ao carregar pagina: ${e}`^);
echo             return null;
echo         }
echo     }
echo.
echo     async carregar_pagina_traduzida_fallback(numero_pagina^) {
echo         const id_pagina = this.gerar_id(numero_pagina^);
echo         const caminho_txt = `paginas/${id_pagina}.txt`;
echo.
echo         try {
echo             const response = await fetch(caminho_txt^);
echo             if (response.ok^) {
echo                 const texto = await response.text(^);
echo                 console.log(`Fallback: Pagina ${id_pagina} carregada em portugues`^);
echo                 return texto;
echo             }
echo         } catch (e^) {
echo             console.log(`Erro ao carregar fallback: ${e}`^);
echo         }
echo         return null;
echo     }
echo.
echo     gerar_id(num^) {
echo         return `p${String(num^).padStart(4, '0'^)}`;
echo     }
echo.
echo     mudar_idioma(novo_idioma^) {
echo         if (this.idiomas_disponiveis.includes(novo_idioma^)^) {
echo             this.idioma_usuario = novo_idioma;
echo             localStorage.setItem('idioma_usuario', novo_idioma^);
echo             console.log(`Idioma alterado para: ${novo_idioma}`^);
echo             this.registrar_telemetria('idioma_alterado', { idioma: novo_idioma }^);
echo             window.location.reload(^);
echo         } else {
echo             console.log(`Idioma nao suportado: ${novo_idioma}`^);
echo         }
echo     }
echo.
echo     registrar_telemetria(evento, dados = {}^) {
echo         const evento_telemetria = {
echo             tipo: 'tradutor',
echo             evento: evento,
echo             idioma: this.idioma_usuario,
echo             ip: this.ip_usuario,
echo             gps: this.gps_usuario,
echo             timestamp: new Date(^).toISOString(^),
echo             ...dados,
echo         };
echo.
echo         if (window.telemetria^) {
echo             window.telemetria.registrar_evento(evento_telemetria^);
echo         }
echo.
echo         console.log('Telemetria registrada:', evento_telemetria^);
echo     }
echo.
echo     obter_idioma_usuario(^) {
echo         return this.idioma_usuario;
echo     }
echo.
echo     obter_idiomas_disponiveis(^) {
echo         return this.idiomas_disponiveis;
echo     }
echo }
echo.
echo window.tradutor = new TradutorAutomatico(^);
echo console.log('Tradutor.js carregado!'^);
) > tradutor.js

echo OK tradutor.js criado!
echo.

REM ═══════════════════════════════════════════════════════════════════════════
REM RESUMO FINAL
REM ═══════════════════════════════════════════════════════════════════════════

echo.
echo ╔═══════════════════════════════════════════════════════════════════════════╗
echo ║ OK TODOS OS PROGRAMAS CRIADOS COM SUCESSO!                              ║
echo ╚═══════════════════════════════════════════════════════════════════════════╝
echo.

echo Arquivos criados:
echo   1 fatiador_will.py (Fatiador + Will + OCR^)
echo   2 tradutor_backend.py (Traducao automatica^)
echo   3 tradutor.js (Tradutor frontend^)
echo.

echo Proximos passos:
echo   1. Copie fatiador_will.py para D:\estudio\fatiador\
echo   2. Copie tradutor_backend.py para D:\estudio\fatiador\
echo   3. Copie tradutor.js para D:\REVISTAHRMAGAZINE\revista_html\
echo   4. Execute: python fatiador_will.py REVISTA_46.pdf
echo   5. Execute: python tradutor_backend.py
echo   6. Inclua no index.html: ^<script src='tradutor.js'^>^</script^>
echo.

echo Dependencias:
echo   pip install pymupdf pillow opencv-python googletrans-new
echo.

echo QUICK + HELIO = IA DO BEM
echo.

pause
