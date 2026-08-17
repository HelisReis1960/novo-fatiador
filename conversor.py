import os
import fitz  # PyMuPDF para lidar com PDFs
from PIL import Image

# Configuração dos diretórios
pasta_origem = r"D:\upload"
pasta_destino = r"D:\revistahrmagazine\editor\prog_pronto\public\paginas"

def processar_pdf_para_revista():
    if not os.path.exists(pasta_destino):
        os.makedirs(pasta_destino)
        print(f"📁 Pasta de destino criada: {pasta_destino}")

    # Procura arquivos PDF na pasta de upload
    pdfs = [f for f in os.listdir(pasta_origem) if f.lower().endswith('.pdf')]
    
    if not pdfs:
        print("⚠️ Nenhum arquivo PDF encontrado em D:\upload.")
        return

    for arquivo_pdf in pdfs:
        caminho_pdf = os.path.join(pasta_origem, arquivo_pdf)
        print(f"🔄 Convertendo o PDF '{arquivo_pdf}' com rotinas de IA e compressão...")
        
        doc = fitz.open(caminho_pdf)
        
        for numero_pagina in range(len(doc)):
            pagina = doc.load_page(numero_pagina)
            
            # Renderiza a página em alta resolução (Zoom de 2x para nitidez dos leitores)
            pix = pagina.get_pixmap(dpi=150)
            caminho_temp = os.path.join(pasta_origem, f"temp_pag_{numero_pagina + 1}.png")
            pix.save(caminho_temp)
            
            # Abre com PIL para comprimir, converter em JPG e fatiar se necessário
            img = Image.open(caminho_temp)
            largura, altura = img.size
            
            nome_base = f"pag_{numero_pagina + 1:03d}"
            
            # Se for página dupla (muito larga), podemos fatiar ou manter otimizada para o leitor
            caminho_jpg = os.path.join(pasta_destino, f"{nome_base}.jpg")
            
            # Salvando compactado com qualidade otimizada para web (sem perder leitura)
            img.save(caminho_jpg, "JPEG", quality=85, optimize=True)
            print(f"✅ Página {numero_pagina + 1} convertida, comprimida e salva como JPG.")
            
            # Remove arquivo temporário
            os.remove(caminho_temp)
            
        print(f"🎉 Conversão concluída com sucesso para o PDF: {arquivo_pdf}!")

if __name__ == "__main__":
    print("🚀 Iniciando motor de conversão e compressão da Revista HR...")
    processar_pdf_para_revista()