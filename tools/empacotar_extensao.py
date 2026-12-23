"""Gera o .zip da extensão para enviar à Chrome Web Store (e ao Microsoft Edge Add-ons).
Uso:  python tools/empacotar_extensao.py
Saída: installer/Raio-Extensao-<versão>.zip          (Chrome, Edge, Brave, Opera...)
       installer/Raio-Extensao-Firefox-<versão>.zip  (mesmos arquivos, com o manifest do Firefox)
(o manifest.json fica na RAIZ de cada zip, como as lojas exigem).
A cada novo envio à loja a "version" do extension/manifest.json precisa ser maior que a anterior."""
import json, os, sys, zipfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXT = os.path.join(RAIZ, "extension")
IGNORAR = {"manter.txt"}            # marcadores de pasta que não fazem parte da extensão


def manifest_firefox(man):
    """O mesmo manifest, no formato do Firefox."""
    ff = json.loads(json.dumps(man))
    ff["background"] = {"scripts": [man["background"]["service_worker"]]}
    ff["browser_specific_settings"] = {"gecko": {
        "id": "extensao@raio-gerenciador",       # não pode mudar depois de publicado
        "strict_min_version": "140.0",
        # o que sai do navegador (vai para o Raio, no próprio computador)
        "data_collection_permissions": {"required": ["authenticationInfo", "browsingActivity", "websiteContent"]},
    }}
    # sem isto o Firefox troca http://127.0.0.1 por https e a extensão não fala com o Raio
    ff["content_security_policy"] = {"extension_pages": "script-src 'self'"}
    return ff


def empacotar(man, dest, firefox):
    n = 0
    with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as z:
        for pasta, _dirs, arquivos in os.walk(EXT):
            for nome in sorted(arquivos):
                if nome in IGNORAR:
                    continue
                full = os.path.join(pasta, nome)
                rel = os.path.relpath(full, EXT).replace(os.sep, "/")
                if firefox and rel == "manifest.json":
                    z.writestr(rel, json.dumps(manifest_firefox(man), ensure_ascii=False, indent=2))
                else:
                    z.write(full, rel)
                n += 1
    print(f"ok: {dest} ({n} arquivos, versão {man['version']})")


def main():
    with open(os.path.join(EXT, "manifest.json"), encoding="utf-8") as f:
        man = json.load(f)
    # confere se todo arquivo citado no manifest existe (a loja recusa o envio se faltar algum)
    refs = set(man.get("icons", {}).values()) | set(man.get("action", {}).get("default_icon", {}).values())
    refs.add(man["background"]["service_worker"])
    for cs in man.get("content_scripts", []):
        refs.update(cs.get("js", []))
    falta = [r for r in sorted(refs) if not os.path.isfile(os.path.join(EXT, r))]
    if falta:
        sys.exit("Faltam arquivos citados no manifest.json: " + ", ".join(falta))
    out_dir = os.path.join(RAIZ, "installer")
    os.makedirs(out_dir, exist_ok=True)
    empacotar(man, os.path.join(out_dir, f"Raio-Extensao-{man['version']}.zip"), False)
    empacotar(man, os.path.join(out_dir, f"Raio-Extensao-Firefox-{man['version']}.zip"), True)

if __name__ == "__main__":
    main()
