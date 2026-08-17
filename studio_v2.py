import os
import threading
import tkinter as tk
from tkinter import filedialog, messagebox
from motor_ia import processar_revista_completa

def executar_conversao(caminho_pdf, status_label):
    try:
        def atualizar_status(msg):
            status_label.config(text=msg)
            root.update_idletasks()

        pasta_saida = processar_revista_completa(caminho_pdf, atualizar_status)
        
        status_label.config(text="Concluído com sucesso!")
        messagebox.showinfo("Sucesso!", f"Processo finalizado com inteligência de OCR e TTS!\n\nArquivos salvos em:\n{pasta_saida}")
        
    except Exception as e:
        messagebox.showerror("Erro Crítico", f"Ocorreu um erro durante o processo:\n{str(e)}")
        status_label.config(text="Erro na execução.")

def selecionar_arquivo(status_label):
    caminho = filedialog.askopenfilename(
        title="Selecione o PDF da revista (Teste v2)",
        filetypes=[("Arquivos PDF", "*.pdf")]
    )
    if caminho:
        status_label.config(text="Iniciando processamento...")
        # Roda em thread separada para não travar a janela do Windows
        threading.Thread(target=executar_conversao, args=(caminho, status_label)).start()

def iniciar_interface():
    global root
    root = tk.Tk()
    root.title("Studio V2 - Teste Modular (HR Magazine)")
    root.geometry("480x260")
    root.resizable(False, False)

    titulo = tk.Label(root, text="Studio V2 - Teste Motor IA", font=("Arial", 14, "bold"))
    titulo.pack(pady=20)

    instrucoes = tk.Label(root, text="Ambiente isolado para testar o OCR\ne a limpeza gramatical sem mexer no oficial.", font=("Arial", 10))
    instrucoes.pack(pady=5)

    status_label = tk.Label(root, text="Aguardando seleção...", font=("Arial", 9, "italic"), fg="gray")

    btn_selecionar = tk.Button(
        root, 
        text="Selecionar PDF e Processar (Teste)", 
        font=("Arial", 11, "bold"), 
        bg="#28a745", 
        fg="white", 
        padx=10, 
        pady=5, 
        command=lambda: selecionar_arquivo(status_label)
    )
    btn_selecionar.pack(pady=15)
    
    status_label.pack(pady=10)

    root.mainloop()

if __name__ == "__main__":
    iniciar_interface()