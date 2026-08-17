"""
═══════════════════════════════════════════════════════════════════════
FATIADOR EDITORIAL PRO — HR Magazine / IA do Bem
═══════════════════════════════════════════════════════════════════════
Autor: Quick + Helio (Comendador Dom Helio Reis)
Versão: 2.5 PRO — Completo (Extração, OCR, ImageMagick, IA do Bem e Voz Play/Stop)
Diretório Padrão: D:\\estudio\\fatiador

RECURSOS:
✅ Extrai páginas do PDF em alta qualidade (DPI 200)
✅ Tratamento avançado de imagem com ImageMagick (Nitidez, Nível de Fundo e Contraste)
✅ Gera JPG otimizado (tamanho eficiente de ~150-350 KB, qualidade 92, progressivo)
✅ Gera WebP leve (qualidade 82, método 6)
✅ Gera cópias auxiliares em /BMP/ e /jpeg/
✅ Gera HTML REAL página por página (com texto limpo, leitor de voz Play/Stop padrão Stop e IA do Bem)
✅ OCR com Tesseract para páginas baseadas em imagem
✅ manifesto.json completo para leitor digital mobile/desktop
═══════════════════════════════════════════════════════════════════════
"""

import os
import sys
import subprocess
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
import fitz  # PyMuPDF
from PIL import Image
import json
import re

# ═══════════════════════════════════════════════════════════════
# CONFIGURAÇÕES
# ═══════════════════════════════════════════════════════════════

CONFIG = {
    "dpi": 200,                    # DPI de extração
    "jpg_quality": 92,             # Qualidade JPG (~150 a 350 KB por página)
    "webp_quality": 82,            # Qualidade WebP
    "max_width": 1200,             # Largura máxima (px)
    "max_height": 1700,            # Altura máxima (px)
    
    # ImageMagick Avançado para Máxima Nitidez Editorial
    "unsharp": "1.5x1.0+0.5+0.02",
    "level": "5%,95%",
    "brightness_contrast": "3x8",
    
    # Caminhos padrão do Windows
    "imagemagick": r"C:\Program Files\ImageMagick-7.1.2-Q16-HDRI\magick.exe",
    "tesseract": r"C:\Program Files\Tesseract-OCR\tesseract.exe",
}

# ═══════════════════════════════════════════════════════════════
# PROCESSAMENTO DE IMAGEM E OCR
# ═══════════════════════════════════════════════════════════════

def melhorar_imagem_imagemagick(entrada, saida):
    try:
        cmd = [
            CONFIG["imagemagick"], "convert", entrada,
            "-resize", f"{CONFIG['max_width']}x{CONFIG['max_height']}>",
            "-colorspace", "sRGB",
            "-level", CONFIG["level"],
            "-unsharp", CONFIG["unsharp"],
            "-brightness-contrast", CONFIG["brightness_contrast"],
            "-quality", "95", "-strip", "-interlace", "Plane", saida
        ]
        subprocess.run(cmd, capture_output=True, check=True)
        return True
    except Exception:
        return False


def ocr_pagina(caminho_imagem):
    try:
        cmd = [CONFIG["tesseract"], caminho_imagem, "stdout", "-l", "por", "--psm", "6"]
        res = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8")
        if res.returncode == 0:
            return res.stdout.strip()
    except Exception:
        pass
    return ""


def comprimir_jpg(entrada, saida, qualidade=92):
    with Image.open(entrada) as img:
        img = img.convert("RGB")
        img.save(saida, "JPEG", quality=qualidade, optimize=True, progressive=True, subsampling="4:2:0")


def gerar_webp(entrada, saida, qualidade=82):
    with Image.open(entrada) as img:
        img = img.convert("RGB")
        img.save(saida, "WEBP", quality=qualidade, method=6)


# ═══════════════════════════════════════════════════════════════
# GERADOR DE HTML COM VOZ (PLAY/STOP) E IA DO BEM
# ═══════════════════════════════════════════════════════════════

def gerar_html_pagina(num_pagina, texto, tem_video=False, nome_video="", total_paginas=60):
    texto_formatado = formatar_texto_html(texto)
    texto_limpo_js = json.dumps(texto.replace('\n', ' '), ensure_ascii=False)
    
    secao_video = ""
    if tem_video:
        secao_video = f"""
    <div class="video-container">
        <video controls preload="metadata" playsinline poster="../jpg/P{num_pagina:04d}.jpg">
            <source src="../mp4/{nome_video}" type="video/mp4">
            Seu navegador não suporta vídeo.
        </video>
        <div class="video-label">▶ Toque para assistir</div>
    </div>"""

    is_impar = (num_pagina % 2 == 1)
    
    # Controles de Voz (Play / Stop padrão Stop) + Botão de IA nas páginas ímpares
    controles_extras = ""
    if is_impar:
        controles_extras = f"""
        <div class="audio-controls">
            <button id="btnPlay" onclick="toggleVoz()" title="Ouvir Página">▶ Play</button>
            <button id="btnStop" onclick="pararVoz()" title="Parar Áudio">■ Stop</button>
        </div>
        <div class='ia-badge' onclick='window.parent.abrirQuick && window.parent.abrirQuick()' title='Quick - IA do Bem'>🤖</div>
        """

    html = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>HR Magazine — Página {num_pagina}</title>
    <style>
        * {{ box-sizing: border-box; margin: 0; padding: 0; }}
        html, body {{
            width: 100%; height: 100%; overflow: hidden;
            font-family: 'Segoe UI', Arial, sans-serif;
            background: #fff; color: #1a1a1a;
        }}
        .page-wrapper {{
            width: 100%; height: 100%; position: relative;
            display: flex; flex-direction: column;
        }}
        .page-bg {{
            position: absolute; top: 0; left: 0; width: 100%; height: 100%; z-index: 1;
        }}
        .page-bg img {{
            width: 100%; height: 100%; object-fit: cover; display: block;
        }}
        .page-content {{
            position: relative; z-index: 2; width: 100%; height: 100%;
            display: flex; flex-direction: column; justify-content: flex-end;
        }}
        .text-overlay {{
            background: linear-gradient(transparent, rgba(255,255,255,0.95) 20%);
            padding: 20px 24px 45px; max-height: 40%; overflow-y: auto;
            font-size: 13px; line-height: 1.7; color: #222;
        }}
        .text-overlay p {{ margin-bottom: 10px; text-align: justify; }}
        .text-overlay:empty {{ display: none; }}
        .video-container {{
            position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%);
            width: 80%; max-width: 500px; z-index: 10; border-radius: 12px;
            overflow: hidden; box-shadow: 0 8px 30px rgba(0,0,0,0.4);
        }}
        .video-container video {{ width: 100%; display: block; border-radius: 12px; }}
        .video-label {{
            position: absolute; bottom: 10px; left: 50%; transform: translateX(-50%);
            background: rgba(0,0,0,0.7); color: #00ffcc; font-size: 11px;
            padding: 4px 12px; border-radius: 20px; pointer-events: none;
        }}
        .page-number {{
            position: absolute; bottom: 8px; right: 12px; font-size: 10px; color: rgba(0,0,0,0.4); z-index: 5;
        }}
        .audio-controls {{
            position: absolute; bottom: 6px; left: 12px; display: flex; gap: 6px; z-index: 5;
        }}
        .audio-controls button {{
            background: rgba(0,0,0,0.75); color: #fff; border: none; padding: 4px 10px;
            font-size: 11px; border-radius: 4px; cursor: pointer; transition: background 0.2s;
        }}
        .audio-controls button:hover {{ background: #005fb8; }}
        .ia-badge {{
            position: absolute; bottom: 6px; left: 50%; transform: translateX(-50%);
            font-size: 16px; opacity: 0.6; z-index: 5; cursor: pointer;
            transition: opacity 0.3s, transform 0.3s;
        }}
        .ia-badge:hover {{ opacity: 1; transform: translateX(-50%) scale(1.2); }}
    </style>
</head>
<body>
    <div class="page-wrapper">
        <div class="page-bg">
            <img src="../webp/P{num_pagina:04d}.webp" alt="Página {num_pagina}" loading="lazy" onerror="this.src='../jpg/P{num_pagina:04d}.jpg'">
        </div>
        <div class="page-content">
            {secao_video}
            <div class="text-overlay">{texto_formatado}</div>
        </div>
        <div class="page-number">{num_pagina} / {total_paginas}</div>
        {controles_extras}
    </div>

    <script>
        // Estado inicial rigorosamente em STOP
        let synth = window.speechSynthesis;
        let utterance = null;
        let textoPagina = {texto_limpo_js};

        function toggleVoz() {{
            if (!synth) return;
            if (synth.speaking && !synth.paused) {{
                synth.pause();
                document.getElementById('btnPlay').innerText = "▶ Continuar";
            }} else if (synth.paused) {{
                synth.resume();
                document.getElementById('btnPlay').innerText = "❚❚ Pausar";
            }} else {{
                if (textoPagina.trim() === "") return;
                utterance = new SpeechSynthesisUtterance(textoPagina);
                utterance.lang = 'pt-BR';
                utterance.rate = 1.0;
                utterance.onend = function() {{
                    document.getElementById('btnPlay').innerText = "▶ Play";
                }};
                synth.speak(utterance);
                document.getElementById('btnPlay').innerText = "❚❚ Pausar";
            }}
        }}

        function pararVoz() {{
            if (synth) {{
                synth.cancel();
                let btn = document.getElementById('btnPlay');
                if (btn) btn.innerText = "▶ Play";
            }}
        }}

        window.addEventListener('beforeunload', () => {{
            if (synth) synth.cancel();
        }});
    </script>
</body>
</html>"""
    return html


def formatar_texto_html(texto):
    if not texto or len(texto.strip()) < 10:
        return ""
    texto = texto.replace('\x00', '').replace('\r\n', '\n').replace('\r', '\n')
    linhas = texto.split('\n')
    linhas_limpas, buffer = [], ""
    for linha in linhas:
        linha = linha.strip()
        if not linha:
            if buffer:
                linhas_limpas.append(buffer)
                buffer = ""
            continue
        if linha.endswith('-'):
            buffer += linha[:-1]
        else:
            buffer += (" " if buffer else "") + linha
    if buffer:
        linhas_limpas.append(buffer)
    
    paragrafos = []
    for p in linhas_limpas:
        if len(p) > 5:
            p = p.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
            paragrafos.append(f"<p>{p}</p>")
    return "\n                ".join(paragrafos)


# ═══════════════════════════════════════════════════════════════
# MOTOR PRINCIPAL
# ═══════════════════════════════════════════════════════════════

def processar_revista(caminho_pdf, callback_progresso, callback_status):
    diretorio_raiz = os.path.dirname(os.path.abspath(caminho_pdf))
    nome_pdf = os.path.basename(caminho_pdf)
    
    pastas = {
        "html": os.path.join(diretorio_raiz, "html"),
        "jpg": os.path.join(diretorio_raiz, "jpg"),
        "webp": os.path.join(diretorio_raiz, "webp"),
        "txt": os.path.join(diretorio_raiz, "txt"),
        "pdf_paginas": os.path.join(diretorio_raiz, "pdf_paginas"),
        "pdf_limpo": os.path.join(diretorio_raiz, "pdf_limpo"),
        "bmp": os.path.join(diretorio_raiz, "BMP"),
        "jpeg": os.path.join(diretorio_raiz, "jpeg"),
        "temp": os.path.join(diretorio_raiz, "_temp"),
    }
    for p in pastas.values():
        os.makedirs(p, exist_ok=True)
    
    pasta_mp4 = os.path.join(diretorio_raiz, "mp4")
    videos_disponiveis = {}
    if os.path.exists(pasta_mp4):
        for arq in os.listdir(pasta_mp4):
            if arq.lower().endswith('.mp4'):
                match = re.search(r'(\d+)', arq)
                if match:
                    videos_disponiveis[int(match.group(1))] = arq

    callback_status("Abrindo PDF...")
    doc = fitz.open(caminho_pdf)
    total_paginas = len(doc)
    
    pdf_limpo_path = os.path.join(pastas["pdf_limpo"], nome_pdf)
    doc_limpo = fitz.open()
    doc_limpo.insert_pdf(doc)
    doc_limpo.save(pdf_limpo_path, garbage=4, deflate=True, clean=True)
    doc_limpo.close()
    callback_progresso(5)
    
    resultados = {"paginas": total_paginas, "com_texto": 0, "com_ocr": 0, "com_video": 0}
    
    for i in range(total_paginas):
        num_pagina = i + 1
        progresso = 5 + int((i / total_paginas) * 90)
        callback_progresso(progresso)
        callback_status(f"Página {num_pagina}/{total_paginas} — Tratando Imagem & Voz...")
        
        pagina = doc[i]
        
        pix = pagina.get_pixmap(dpi=CONFIG["dpi"])
        caminho_temp = os.path.join(pastas["temp"], f"temp_{num_pagina:04d}.png")
        pix.save(caminho_temp)
        
        caminho_melhorado = os.path.join(pastas["temp"], f"melhorado_{num_pagina:04d}.png")
        sucesso_magick = melhorar_imagem_imagemagick(caminho_temp, caminho_melhorado)
        if not sucesso_magick:
            caminho_melhorado = caminho_temp
            
        caminho_jpg = os.path.join(pastas["jpg"], f"P{num_pagina:04d}.jpg")
        comprimir_jpg(caminho_melhorado, caminho_jpg, CONFIG["jpg_quality"])
        gerar_webp(caminho_melhorado, os.path.join(pastas["webp"], f"P{num_pagina:04d}.webp"), CONFIG["webp_quality"])
        
        comprimir_jpg(caminho_melhorado, os.path.join(pastas["jpeg"], f"P{num_pagina:04d}.jpeg"), CONFIG["jpg_quality"])
        with Image.open(caminho_melhorado) as img_bmp:
            img_bmp.save(os.path.join(pastas["bmp"], f"P{num_pagina:04d}.bmp"), "BMP")
        
        texto = pagina.get_text().strip()
        if len(texto) < 20:
            texto_ocr = ocr_pagina(caminho_melhorado)
            if texto_ocr:
                texto = texto_ocr
                resultados["com_ocr"] += 1
        else:
            resultados["com_texto"] += 1
            
        with open(os.path.join(pastas["txt"], f"P{num_pagina:04d}.txt"), "w", encoding="utf-8") as f:
            f.write(texto)
            
        doc_pag = fitz.open()
        doc_pag.insert_pdf(doc, from_page=i, to_page=i)
        doc_pag.save(os.path.join(pastas["pdf_paginas"], f"P{num_pagina:04d}.pdf"), garbage=4, deflate=True, clean=True)
        doc_pag.close()
        
        tem_video = num_pagina in videos_disponiveis
        if tem_video:
            resultados["com_video"] += 1
            
        html_conteudo = gerar_html_pagina(num_pagina, texto, tem_video, videos_disponiveis.get(num_pagina, ""), total_paginas)
        with open(os.path.join(pastas["html"], f"P{num_pagina:04d}.html"), "w", encoding="utf-8") as f:
            f.write(html_conteudo)
            
        if os.path.exists(caminho_temp): os.remove(caminho_temp)
        if sucesso_magick and os.path.exists(caminho_melhorado): os.remove(caminho_melhorado)
        
    doc.close()
    try: os.rmdir(pastas["temp"])
    except OSError: pass
    
    manifesto = {
        "revista": "HR Magazine", "edicao": "47", "ano": "2026", "mes": "Agosto",
        "totalPaginas": total_paginas, "formato": "html",
        "paginas": [{"numero": i, "html": f"html/P{i:04d}.html", "jpg": f"jpg/P{i:04d}.jpg", "webp": f"webp/P{i:04d}.webp", "temVideo": i in videos_disponiveis} for i in range(1, total_paginas + 1)]
    }
    with open(os.path.join(diretorio_raiz, "manifesto.json"), "w", encoding="utf-8") as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=2)
        
    callback_progresso(100)
    callback_status("✅ Concluído com sucesso!")
    return diretorio_raiz, resultados


# ═══════════════════════════════════════════════════════════════
# INTERFACE GRÁFICA (GUI)
# ═══════════════════════════════════════════════════════════════

class FatiadorApp:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("⚡ Fatiador Editorial PRO — HR Magazine")
        self.root.geometry("520x420")
        self.root.resizable(False, False)
        self.root.configure(bg="#0c0f17")
        self.criar_interface()
        
    def criar_interface(self):
        frame = tk.Frame(self.root, bg="#0c0f17")
        frame.pack(fill="both", expand=True, padx=20, pady=20)
        
        tk.Label(frame, text="⚡ Fatiador Editorial PRO", font=("Segoe UI", 16, "bold"), fg="#00ffcc", bg="#0c0f17").pack(pady=(0, 5))
        tk.Label(frame, text="Extração com Voz Play/Stop • OCR • IA do Bem", font=("Segoe UI", 9), fg="#9ca3af", bg="#0c0f17").pack(pady=(0, 20))
        
        self.progresso = ttk.Progressbar(frame, length=460, mode="determinate")
        self.progresso.pack(fill="x", pady=10)
        
        self.label_status = tk.Label(frame, text="Pronto para iniciar a extração em D:\\estudio\\fatiador...", font=("Segoe UI", 9), fg="#ccc", bg="#0c0f17")
        self.label_status.pack(pady=5)
        
        self.label_porcentagem = tk.Label(frame, text="0%", font=("Segoe UI", 12, "bold"), fg="#00ffcc", bg="#0c0f17")
        self.label_porcentagem.pack(pady=5)
        
        self.btn = tk.Button(frame, text="📂 Selecionar PDF e Fatiar Revista", font=("Segoe UI", 11, "bold"), bg="#005fb8", fg="white", padx=15, pady=10, relief="flat", cursor="hand2", command=self.executar_fatiador)
        self.btn.pack(fill="x", pady=(20, 0))
        
    def atualizar_progresso(self, valor):
        self.progresso["value"] = valor
        self.label_porcentagem.config(text=f"{valor}%")
        self.root.update_idletasks()
        
    def atualizar_status(self, msg):
        self.label_status.config(text=msg)
        self.root.update_idletasks()
        
    def executar_fatiador(self):
        caminho = filedialog.askopenfilename(initialdir=r"D:\estudio\fatiador", title="Selecione o PDF da Revista", filetypes=[("Arquivos PDF", "*.pdf")])
        if not caminho:
            return
            
        self.btn.config(state="disabled", text="⏳ Processando Revista...")
        
        def run():
            try:
                diretorio, res = processar_revista(caminho, self.atualizar_progresso, self.atualizar_status)
                messagebox.showinfo("Sucesso!", f"Revista fatiada com sucesso!\n\nPáginas: {res['paginas']}\nSalvo em: {diretorio}")
            except Exception as e:
                messagebox.showerror("Erro", f"Ocorreu um erro:\n{str(e)}")
            finally:
                self.btn.config(state="normal", text="📂 Selecionar PDF e Fatiar Revista")
                
        threading.Thread(target=run, daemon=True).start()
        
    def run(self):
        self.root.mainloop()

if __name__ == "__main__":
    FatiadorApp().run()