# Copia o APP_VERSION do raio.py para o installer.iss e o version_info.txt (usado pelo GitHub Actions e pelo build.bat).
import os, re

os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
v = re.search(r'^APP_VERSION = "([\d.]+)"', open("raio.py", encoding="utf-8").read(), re.M)[1]
quatro = (v.split(".") + ["0", "0", "0"])[:4]


def troca(arquivo, padrao, novo):
    with open(arquivo, "rb") as f:
        texto = f.read().decode("utf-8")
    texto, n = re.subn(padrao, novo, texto)
    assert n, f"{arquivo}: não achei {padrao}"
    with open(arquivo, "wb") as f:
        f.write(texto.encode("utf-8"))


troca("installer.iss", r"(?m)^AppVersion=[\d.]+", "AppVersion=" + v)
troca("version_info.txt", r"(filevers|prodvers)=\([\d, ]+\)", r"\1=(" + ", ".join(quatro) + ")")
troca("version_info.txt", r"'(FileVersion|ProductVersion)', '[\d.]+'", r"'\1', '" + ".".join(quatro) + "'")
print("versão", v)
