# Setup do ambiente de nuvem (referência)

Cópia de referência de `scripts/nuvem/` do repositório `samuelalvesg/Symmetris`, onde os scripts são mantidos e usados
(branch `chore/script-setup-nuvem`, PR #118). Prepara uma sessão de nuvem (Ubuntu 24.04, x86_64) com as mesmas
ferramentas e versões das imagens daqui, instaladas direto na máquina em vez de numa imagem: .NET 10, Flutter 3.50.0
(tarball conferido pelo sha256 do manifesto, como em `docker/flutter-image`), Rust, Docker e extras opcionais.
Um script por ferramenta, como uma pasta por imagem em `docker/`. Ao mudar uma versão numa imagem, vale mudar aqui e no
Symmetris também. `repos.sh` é específico dos repositórios do Symmetris.

| Script | O que faz |
|---|---|
| `setup-ambiente.sh` | Orquestrador: escolhe os módulos pelas variáveis `INSTALL_*` e roda `verificar.sh` no fim |
| `base.sh` | Pacotes de sistema (curl, git, jq, xz, toolchain nativa do cargokit) |
| `dotnet.sh` | SDK .NET 10 pelo apt (o domínio da Microsoft é bloqueado na nuvem) |
| `flutter.sh` | Flutter pelo tarball oficial, conferido pelo sha256 do manifesto de releases |
| `rust.sh` | Reaproveita o rustup da máquina ou instala em `/opt`; `RUST_NIGHTLY` opcional para o build Web |
| `docker.sh` | Docker e o comando `start-docker` (o daemon não sobrevive entre sessões) |
| `linux-desktop.sh` | Libs de `flutter build linux` (opcional) |
| `graphify.sh` | CLI do graphify (opcional, experimento) |
| `repos.sh` | Submódulos e `dotnet tool restore` dos clones achados em `/home/user` e `/home/claude` |
| `verificar.sh` | Confere versões e sai com 1 se falta algo obrigatório |
| `montar-script-unico.sh` | Gera um arquivo só, com todos os módulos, para colar no campo "Setup script" do ambiente |

```bash
bash ambiente-nuvem/setup-ambiente.sh                                   # a partir de um clone
INSTALL_LINUX_DESKTOP_DEPS=1 INSTALL_GRAPHIFY=1 bash ambiente-nuvem/setup-ambiente.sh
bash ambiente-nuvem/verificar.sh                                        # início de sessão: precisa rodar de novo?
bash ambiente-nuvem/montar-script-unico.sh > /tmp/setup-nuvem.sh        # para o campo do ambiente
```

Variáveis principais: `INSTALL_DOTNET`, `INSTALL_FLUTTER`, `INSTALL_RUST`, `INSTALL_DOCKER` (padrão 1),
`INSTALL_LINUX_DESKTOP_DEPS`, `INSTALL_GRAPHIFY`, `INSTALL_MELOS` (padrão 0), `PREPARE_REPOS` (padrão 1),
`FLUTTER_VERSION`, `DOTNET_MAJOR`, `RUST_TOOLCHAIN`, `RUST_COMPONENTS`, `RUST_TARGETS`, `RUST_NIGHTLY`, `START_DOCKER`.

Se o campo do ambiente rodar antes dos clones existirem, `repos.sh` não acha nada; basta rodar
`bash ambiente-nuvem/repos.sh` depois de clonar.
