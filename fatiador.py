import os
import json
import fitz  # PyMuPDF
from PIL import Image

# Configuração dos diretórios
pasta_origem = r"D:\upload"
pasta_projeto = r"D:\revistahrmagazine\editor\prog_pronto"
pasta_destino_img = os.path.join(pasta_projeto, "public", "paginas")
arquivo_pdf_nome = "REVISTA_46.pdf"

# Dicionário oficial com os contextos da IA do Bem por página da Edição 46
CONTEXTOS_IA = {
    1: {"secao": "Capa", "tema": "Karen Jordão - A Encantadora de Cães e Inovação Digital", "ia_ativa": True},
    3: {"secao": "Apresentação", "tema": "Guia de Interação com IA e Acessibilidade Global", "ia_ativa": True},
    7: {"secao": "Editorial", "tema": "Solstício de Inverno e Bem-viver por Joyce Reis", "ia_ativa": True},
    12: {"secao": "Capa / Comportamento", "tema": "Karen Jordão: Adestramento consciente e saúde mental", "ia_ativa": True},
    16: {"secao": "Tecnologia", "tema": "O Futuro da Leitura: Audioleitura Global e Libras Nativo", "ia_ativa": True},
    18: {"secao": "Sociedade", "tema": "A Última Fronteira Humana: Geração de 1952 a 1979", "ia_ativa": True},
    22: {"secao": "Especial Inverno", "tema": "Conexões de Inverno: Casa Inteligente e Roteiros", "ia_ativa": True},
    28: {"secao": "Crônica", "tema": "Maristela Pozitano: 'Quando foi a última vez que você teve medo?'", "ia_ativa": True},
    33: {"secao": "Amigo Pet", "tema": "Dra. Cláudia Araújo: Dia Mundial das Zoonoses e Vacinação", "ia_ativa": True},
    40: {"secao": "Poesia", "tema": "Mauro A. Evaristo: Meus Nudes (Poesia e Conexão Humana)", "ia_ativa": True},
    42: {"secao": "Cultura", "tema": "A Revolução do Feito à Mão e Mindfulness", "ia_ativa": True},
    46: {"secao": "Educação", "tema": "O Pilar Invisível: Educação, Empatia e Progresso Social", "ia_ativa": True},
    50: {"secao": "Esportes", "tema": "A Metamorfose do Futebol na Copa do Mundo 2026", "ia_ativa": True},
    54: {"secao": "Homenagem", "tema": "Professor Luiz Roberto Nascimento: Comendador do Elo Social", "ia_ativa": True},
    56: {"secao": "Segurança", "tema": "Cremildo Vigilante: A Voz e a Defesa da Segurança Privada", "ia_ativa": True}
}

def fatiar_e_contextualizar():
    caminho_pdf = os.path.join(pasta_origem, arquivo_pdf_nome)
    
    if not os.path.exists(caminho_pdf):
        print(f"❌ Erro: O arquivo {arquivo_pdf_nome} não foi localizado em {pasta_origem}.")
        return

    if not os.path.exists(pasta_destino_img):
        os.makedirs(pasta_destino_img)

    print(f"📖 Iniciando fatiamento do PDF e mapeamento da IA do Bem...")
    doc = fitz.open(caminho_pdf)
    metadados_paginas = []

    for numero_pagina in range(len(doc)):
        num_pag_real = numero_pagina + 1
        pagina = doc.load_page(numero_pagina)
        
        # Renderização limpa em alta definição (DPI 150)
        pix = pagina.get_pixmap(dpi=150)
        nome_arquivo = f"pag_{num_pag_real:03d}.jpg"
        caminho_jpg = os.path.join(pasta_destino_img, nome_arquivo)
        
        img_temp = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
        img_temp.save(caminho_jpg, "JPEG", quality=85, optimize=True)
        
        # Vincula os dados de IA ou aplica padrão genérico se for página intermediária
        info_ia = CONTEXTOS_IA.get(num_pag_real, {
            "secao": "Conteúdo da Edição", 
            "tema": "Leitura Dinâmica e Acessibilidade HR Magazine", 
            "ia_ativa": True
        })
        
        metadados_paginas.append({
            "pagina": num_pag_real,
            "arquivo": nome_arquivo,
            "secao": info_ia["secao"],
            "tema_principal": info_ia["tema"],
            "ia_bem_ativa": info_ia["ia_ativa"]
        })
        
        print(f"✅ Página {num_pag_real} fatiada e integrada.")

    # Grava o JSON central para uso na aplicação web
    caminho_json = os.path.join(pasta_projeto, "public", "paginas_ia_contexto.json")
    with open(caminho_json, "w", encoding="utf-8") as f:
        json.dump(metadados_paginas, f, ensure_ascii=False, indent=4)
        
    print(f"🎉 Processo finalizado com sucesso! Arquivos prontos em {pasta_projeto}")

if __name__ == "__main__":
    fatiar_e_contextualizar()