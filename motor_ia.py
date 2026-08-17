import os
import fitz  # PyMuPDF
from PIL import Image

def processar_revista_completa(caminho_pdf, atualizar_status):
    diretorio_raiz = os.path.dirname(os.path.abspath(__file__))
    
    # Mapeamento unificado e estrito de todas as pastas de destino na raiz
    pastas = {
        "html": os.path.join(diretorio_raiz, "html"),
        "jpg": os.path.join(diretorio_raiz, "jpg"),
        "webp": os.path.join(diretorio_raiz, "webp"),
        "bmp": os.path.join(diretorio_raiz, "bmp"),
        "txt": os.path.join(diretorio_raiz, "txt"),
        "pdf_limpo": os.path.join(diretorio_raiz, "pdf´s"),
        "mp3": os.path.join(diretorio_raiz, "pages_mp3"),
        "vlibras": os.path.join(diretorio_raiz, "pages_vlibras")
    }
    
    # Garante a existência física de cada pasta na raiz
    for pasta in pastas.values():
        os.makedirs(pasta, exist_ok=True)
        
    atualizar_status("Abrindo e analisando o PDF...")
    doc = fitz.open(caminho_pdf)
    total_paginas = len(doc)
    
    # Geração do PDF limpo
    atualizar_status("Gerando PDF limpo...")
    pdf_limpo_path = os.path.join(pastas["pdf_limpo"], "revista_limpa.pdf")
    doc.save(pdf_limpo_path)
    
    # Processamento página por página
    for i, pagina in enumerate(doc, start=1):
        atualizar_status(f"Processando página {i} de {total_paginas}...")
        
        # Extração de texto para TXT e VLibras
        texto = pagina.get_text()
        caminho_txt = os.path.join(pastas["txt"], f"{i}.txt")
        with open(caminho_txt, "w", encoding="utf-8") as f:
            f.write(texto)
            
        caminho_vlibras = os.path.join(pastas["vlibras"], f"{i}.txt")
        with open(caminho_vlibras, "w", encoding="utf-8") as f:
            f.write(texto)
            
        # Renderização da imagem via PyMuPDF
        pix = pagina.get_pixmap(dpi=150)
        caminho_temp = os.path.join(diretorio_raiz, f"temp_{i}.png")
        pix.save(caminho_temp)
        
        # Conversão para JPG, WebP e BMP nas respectivas pastas
        with Image.open(caminho_temp) as img:
            img.convert("RGB").save(os.path.join(pastas["jpg"], f"pagina_{i}.jpg"), "JPEG", quality=90)
            img.save(os.path.join(pastas["webp"], f"pagina_{i}.webp"), "WEBP", quality=85)
            img.save(os.path.join(pastas["bmp"], f"pagina_{i}.bmp"), "BMP")
            
        # Remove o arquivo temporário
        if os.path.exists(caminho_temp):
            os.remove(caminho_temp)
            
        # Geração da página HTML correspondente
        conteudo_html = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <title>Página {i}</title>
    <style>
        body {{ background-color: #222; color: #fff; display: flex; justify-content: center; align-items: center; height: 100vh; margin: 0; }}
        .pagina-container {{ max-width: 800px; text-align: center; }}
        img {{ max-width: 100%; height: auto; box-shadow: 0 4px 15px rgba(0,0,0,0.5); }}
    </style>
</head>
<body>
    <div class="pagina-container">
        <h1>Página {i}</h1>
        <img src="../jpg/pagina_{i}.jpg" alt="Página {i}">
    </div>
</body>
</html>
"""
        with open(os.path.join(pastas["html"], f"pagina_{i}.html"), "w", encoding="utf-8") as f:
            f.write(conteudo_html)
            
    doc.close()
    return diretorio_raiz