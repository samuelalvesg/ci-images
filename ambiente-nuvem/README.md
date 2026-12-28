# Setup do ambiente de nuvem

Prepara uma sessão de nuvem do Claude Code (Ubuntu 24.04, x86_64) para os repositórios que usam estas imagens:
Symmetris (backend .NET, frontend Flutter com Rust), vauedge (Rust) e outros apps Flutter, Rust ou .NET. Instala as
mesmas ferramentas e versões das imagens de `docker/`, direto na máquina em vez de numa imagem, porque a sessão não roda
dentro de um contêiner. Aproveita o que a imagem da nuvem já traz (rustup, Node, Python, uv, Docker) e só instala o que
falta. Um script por ferramenta, como uma pasta por imagem em `docker/`.

As versões ficam todas em `lib.sh`, com o `Dockerfile` de onde vêm. Ao mudar uma versão numa imagem, mude ali também.
A cópia em `scripts/nuvem/` do Symmetris segue esta pasta.

| Script | O que faz |
|---|---|
| `setup-ambiente.sh` | Orquestrador: escolhe os módulos pelas variáveis `INSTALL_*`, mostra o tempo de cada um e roda a verificação no fim |
| `lib.sh` | Funções comuns e as versões (.NET, Flutter, nightly do Rust, FRB, wasm-pack, binaryen, protoc_plugin) |
| `base.sh` | Pacotes de sistema (curl, git, jq, xz, toolchain nativa do cargokit, libssl-dev) |
| `dotnet.sh` | SDK .NET 10 pelo apt (o domínio da Microsoft é bloqueado na nuvem) e `dotnet-ef` pelo nuget.org |
| `flutter.sh` | Flutter pelo tarball oficial, conferido pelo sha256 do manifesto de releases |
| `rust.sh` | Reaproveita o rustup da máquina ou instala em `/opt`; pré-instala as toolchains fixadas pelos repos (`RUST_EXTRA_TOOLCHAINS`) e o `musl-tools` |
| `rust-web.sh` | Build Web com Rust: nightly datada com `rust-src` e `wasm32`, `flutter_rust_bridge_codegen` (compilado com `cargo install`, alguns minutos na 1ª vez), `wasm-pack` e `wasm-opt` conferidos por sha256 |
| `proto.sh` | `protoc` (apt) e `protoc-gen-dart` (pub.dev) |
| `docker.sh` | Docker e o comando `start-docker` (o daemon não sobrevive entre sessões) |
| `linux-desktop.sh` | Libs de `flutter build linux` (opcional) |
| `graphify.sh` | CLI do graphify (opcional, experimento) |
| `repos.sh` | Instala e roda `prepare-repos`: em cada clone achado, submódulos, `dotnet tool restore` e as toolchains de cada `rust-toolchain.toml` |
| `verificar.sh` | Instala e roda `check-dev-env`: confere versões e sai com 1 se falta algo obrigatório |
| `montar-script-unico.sh` | Gera um arquivo só, com todos os módulos, para colar no campo "Setup script" do ambiente (uns 27 mil caracteres) |
| `bootstrap.sh` | Versão curta para o campo (cerca de 1 mil caracteres): baixa esta pasta num commit fixo pelo raw.githubusercontent.com e roda `setup-ambiente.sh` |

```bash
bash ambiente-nuvem/setup-ambiente.sh                                   # a partir de um clone
INSTALL_RUST_WEB=0 INSTALL_PROTO=0 bash ambiente-nuvem/setup-ambiente.sh   # sem as ferramentas do build Web
bash ambiente-nuvem/montar-script-unico.sh > /tmp/setup-nuvem.sh        # para o campo do ambiente
```

Se o campo do ambiente não aceitar o arquivo único, cole `bootstrap.sh` trocando `main` por um hash de commit deste
repositório: o hash fixa exatamente uma versão dos arquivos.

Depois do setup, numa sessão nova:

```bash
check-dev-env    # falta alguma coisa?
prepare-repos    # depois de clonar (o campo do ambiente pode rodar antes dos clones existirem)
start-docker     # antes dos testes [DatabaseFact]
```

Variáveis: `INSTALL_DOTNET`, `INSTALL_FLUTTER`, `INSTALL_RUST`, `INSTALL_RUST_WEB`, `INSTALL_PROTO`, `INSTALL_DOCKER`
(padrão 1), `INSTALL_LINUX_DESKTOP_DEPS`, `INSTALL_GRAPHIFY`, `INSTALL_MELOS` (padrão 0), `INSTALL_DOTNET_EF`,
`PREPARE_REPOS` (padrão 1), `START_DOCKER`, as versões de `lib.sh`, `RUST_TOOLCHAIN`, `RUST_COMPONENTS`, `RUST_TARGETS`,
`RUST_EXTRA_TOOLCHAINS` (`"1.100.1:x86_64-unknown-linux-musl,wasm32-unknown-unknown 1.95:wasm32-unknown-unknown"`),
`REPO_ROOTS` (`/home/user /home/claude`), `DEV_ENV_FILE` (`/etc/profile.d/dev-env.sh`; `SYMMETRIS_ENV_FILE` ainda vale).

Um submódulo privado (como `vauedge-proto`) só baixa quando esse repositório também está ligado à sessão; o
`prepare-repos` avisa e segue.
