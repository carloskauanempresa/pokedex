_yad() {
    yad --center --borders=12 "$@" 2>/dev/null
}

escapar_markup() {
    printf '%s' "${1-}" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

_flag_para_yad()  { [[ "${1-}" == "1" ]] && printf 'TRUE' || printf 'FALSE'; }
_yad_para_flag()  { [[ "${1-}" == "TRUE" ]] && printf '1' || printf '0'; }

_inteiro_ou_padrao() {
    if [[ "${1-}" =~ ^[0-9]+$ ]]; then
        printf '%s' "$((10#$1))"
    else
        printf '%s' "$2"
    fi
}

# ---------- Formatação de textos exibidos nas tabelas ------------------------

# formatar_insignias "rocha cascata" -> "🪨 Rocha  💧 Cascata"
formatar_insignias() {
    local -a tokens=()
    local token rotulo saida=""

    read -r -a tokens <<< "${1-}"
    if (( ${#tokens[@]} == 0 )); then
        printf 'Nenhuma'
        return 0
    fi
    for token in "${tokens[@]}"; do
        rotulo=$(rotulo_insignia "$token") || continue
        saida+="${saida:+  }${rotulo}"
    done
    printf '%s' "$saida"
}

formatar_achado() {
    local tipo="${1-}" palavra="${2-}"
    case "$tipo" in
        dicionario) printf '🚨 ALERTA: encontrada no dicionário (%s)' "$palavra" ;;
        leetspeak)  printf '🚨 ALERTA: palavra fraca disfarçada (%s)' "$palavra" ;;
        embutida)   printf '⚠️ Contém palavra fraca: %s' "$palavra" ;;
        *)          printf '✅ Não identificada na lista consultada' ;;
    esac
}

formatar_classificacao() {
    case "${1-}" in
        aprovada)   printf '✅ Aprovada pela política local' ;;
        observacao) printf '⚠️ Em observação' ;;
        *)          printf '🚨 Reprovada' ;;
    esac
}

# =============================================================================
# JANELAS
# =============================================================================

mostrar_mensagem_erro() {
    local msg
    msg=$(escapar_markup "${1-Ocorreu um erro.}")
    _yad --title="PokéSecurity — Atenção" --image="dialog-error" --width=420 \
        --text="<b>🚨 Ops, treinador!</b>"$'\n\n'"${msg}" \
        --button="OK:0"
}

mostrar_mensagem_info() {
    local msg
    msg=$(escapar_markup "${1-}")
    _yad --title="PokéSecurity" --image="dialog-information" --width=420 \
        --text="${msg}" \
        --button="OK:0"
}

# -----------------------------------------------------------------------------
# mostrar_boas_vindas NOME POKEMON
# -----------------------------------------------------------------------------
mostrar_boas_vindas() {
    local nome pokemon
    nome=$(escapar_markup "${1-}")
    pokemon=$(escapar_markup "${2-}")

    _yad --title="PokéSecurity — Boas-vindas" --image="dialog-information" --width=460 \
        --text="<big><b>Olá, ${nome}!</b></big>"$'\n\n'"O <b>${pokemon}</b> foi escolhido como seu Pokémon inicial."$'\n'"Vamos proteger sua conta da Liga Pokémon! ⚡" \
        --button="Vamos lá!:0"
}

# -----------------------------------------------------------------------------
# mostrar_formulario_treinador [NOME_ATUAL] [POKEMON_ATUAL]
#   TELA 1 — Identidade. Imprime "nome|pokemon|" e retorna 0; retorna 1 se cancelar.
#   O Pokémon é um combo editável (CBE): escolhe-se da lista ou digita-se outro.
# -----------------------------------------------------------------------------
mostrar_formulario_treinador() {
    local nome="${1-}" pokemon="${2-}" saida
    local lista="Pikachu!Charmander!Bulbasaur!Squirtle!Eevee!Togepi!Mudkip!Chikorita"

    # Se o usuário já tinha escolhido algo, esse valor vira o primeiro da lista
    [[ -n "$pokemon" ]] && lista="${pokemon}!${lista}"

    saida=$(_yad --form --title="PokéSecurity — Identidade do Treinador" --width=460 \
        --text="<big><b>⚡ Identifique-se, Treinador! ⚡</b></big>"$'\n'"Informe seus dados para entrar na Central de Segurança." \
        --field="Nome ou apelido" \
        --field="Pokémon inicial favorito:CBE" \
        --button="Cancelar:1" --button="Entrar:0" \
        -- "$nome" "$lista") || return 1

    printf '%s\n' "$saida"
}

# -----------------------------------------------------------------------------
# mostrar_menu_principal NOME POKEMON
#   Imprime o nome da ação escolhida: gerar | auditar | wordlist | info | sair
#   Cada botão tem um código de saída próprio (10, 11...) -> sem precisar
#   interpretar texto: o "case" abaixo traduz o código em um nome.
# -----------------------------------------------------------------------------
mostrar_menu_principal() {
    local nome pokemon codigo
    nome=$(escapar_markup "${1-}")
    pokemon=$(escapar_markup "${2-}")

    _yad --title="PokéSecurity — Menu Principal" --image="dialog-password" --width=720 \
        --text="<big><b>⚡ PokéSecurity ⚡</b></big>"$'\n'"<i>Central de Segurança da Liga Pokémon</i>"$'\n\n'"Treinador: <b>${nome}</b>    Parceiro: <b>${pokemon}</b>"$'\n\n'"O que deseja fazer?" \
        --button="🔐 Gerar senhas:10" \
        --button="🔎 Auditar uma senha:11" \
        --button="📚 Trocar wordlist:12" \
        --button="ℹ️ Informações:13" \
        --button="🚪 Sair:99"
    codigo=$?

    case "$codigo" in
        10) printf 'gerar\n'    ;;
        11) printf 'auditar\n'  ;;
        12) printf 'wordlist\n' ;;
        13) printf 'info\n'     ;;
        *)  printf 'sair\n'     ;;   # 99, Esc, fechar a janela...
    esac
}

# -----------------------------------------------------------------------------
# mostrar_formulario_senha TAMANHO F_MIN F_MAI F_NUM F_ESP Q_MIN Q_MAI Q_NUM Q_ESP
#   TELA 2 — Configuração. Os argumentos são os valores atuais (pré-preenchem o
#   formulário). Imprime a configuração escolhida no MESMO formato, separada
#   por ";" (ex.: 12;1;1;1;1;2;2;2;1), e retorna 0. Retorna 1 se cancelar.
#   Detalhes do YAD (TRUE/FALSE, decimais) ficam escondidos aqui dentro.
# -----------------------------------------------------------------------------
mostrar_formulario_senha() {
    local -a args=("$@")
    local -a padroes_q=(2 2 2 1)
    local -a flags=() quantidades=()
    local tamanho i saida t f1 f2 f3 f4 q1 q2 q3 q4

    tamanho=$(_inteiro_ou_padrao "${args[0]-}" 12)
    for i in 0 1 2 3; do
        flags[i]=$(_flag_para_yad "${args[1+i]-1}")
        quantidades[i]=$(_inteiro_ou_padrao "${args[5+i]-}" "${padroes_q[i]}")
    done

    saida=$(_yad --form --title="PokéSecurity — Gerador de Senhas" --width=500 \
        --text="<big><b>🔐 Configure suas senhas</b></big>"$'\n'"Marque as categorias e informe o mínimo de cada uma."$'\n'"<i>Categoria desmarcada deve ter mínimo 0.</i>" \
        --field="Tamanho da senha (6 a 18):NUM" \
        --field="Usar letras minúsculas (a-z):CHK" \
        --field="      ↳ mínimo de minúsculas:NUM" \
        --field="Usar letras MAIÚSCULAS (A-Z):CHK" \
        --field="      ↳ mínimo de maiúsculas:NUM" \
        --field="Usar números (0-9):CHK" \
        --field="      ↳ mínimo de números:NUM" \
        --field="Usar caracteres especiais (!@#...):CHK" \
        --field="      ↳ mínimo de especiais:NUM" \
        --button="Cancelar:1" --button="⚡ Gerar senhas:0" \
        -- \
        "${tamanho}!1..64!1!0" \
        "${flags[0]}" "${quantidades[0]}!0..64!1!0" \
        "${flags[1]}" "${quantidades[1]}!0..64!1!0" \
        "${flags[2]}" "${quantidades[2]}!0..64!1!0" \
        "${flags[3]}" "${quantidades[3]}!0..64!1!0") || return 1

    IFS='|' read -r t f1 q1 f2 q2 f3 q3 f4 q4 _ <<< "$saida"

    printf '%s;%s;%s;%s;%s;%s;%s;%s;%s\n' \
        "${t%%.*}" \
        "$(_yad_para_flag "$f1")" "$(_yad_para_flag "$f2")" \
        "$(_yad_para_flag "$f3")" "$(_yad_para_flag "$f4")" \
        "${q1%%.*}" "${q2%%.*}" "${q3%%.*}" "${q4%%.*}"
}

# -----------------------------------------------------------------------------
# mostrar_resultados MODO HA_ALERTA CELULA...
#   TELA 3 — Resultados. MODO: "geracao" ou "manual".
#   HA_ALERTA: 1 se alguma senha teve correspondência no dicionário.
#   CÉLULAS: 4 por linha (senha, insígnias, auditoria, classificação).
#   Retorno: 0 = voltar ao menu | 10 = novo conjunto | 11 = reconfigurar
# -----------------------------------------------------------------------------
mostrar_resultados() {
    local modo="${1:-geracao}" ha_alerta="${2:-0}" texto codigo
    shift 2

    texto="<big><b>🏆 Resultado da Auditoria</b></big>"
    if [[ "$ha_alerta" == "1" ]]; then
        texto+=$'\n'"<span foreground='red'><b>🚨 ALERTA da Equipe Rocket: há senha(s) com palavra fraca do dicionário!</b></span>"
    else
        texto+=$'\n'"✅ Nenhuma senha apresentou correspondência na lista consultada."
    fi
    texto+=$'\n'"<i>As insígnias são critérios didáticos, não uma certificação real de segurança.</i>"

    local -a botoes=()
    if [[ "$modo" == "geracao" ]]; then
        botoes+=(--button="⚙️ Reconfigurar:11" --button="🔄 Novo conjunto:10")
    fi
    botoes+=(--button="↩️ Menu principal:0")

    _yad --list --title="PokéSecurity — Resultados" --width=1000 --height=320 \
        --text="$texto" \
        --column="Senha" --column="Insígnias conquistadas" \
        --column="Auditoria no dicionário" --column="Classificação" \
        "${botoes[@]}" \
        -- "$@" >/dev/null
    codigo=$?

    case "$codigo" in
        10) return 10 ;;
        11) return 11 ;;
        *)  return 0  ;;
    esac
}

# -----------------------------------------------------------------------------
# pedir_senha_manual
#   Pede uma senha DE TESTE (com os caracteres escondidos). Imprime a senha.
#   Retorna 1 se cancelar.
# -----------------------------------------------------------------------------
pedir_senha_manual() {
    local senha

    senha=$(_yad --entry --hide-text --title="PokéSecurity — Auditoria manual" --width=460 \
        --text="<b>🔎 Auditoria manual</b>"$'\n'"Digite uma senha <b>de teste</b> (ex.: p4t0, P@ssw0rd, pikachu2026)."$'\n'"<i>Não use senhas reais!</i>" \
        --button="Cancelar:1" --button="Auditar:0") || return 1

    printf '%s\n' "$senha"
}

# -----------------------------------------------------------------------------
# escolher_arquivo_wordlist [PASTA_INICIAL]
#   Abre o seletor de arquivos. Imprime o caminho escolhido; retorna 1 se cancelar.
# -----------------------------------------------------------------------------
escolher_arquivo_wordlist() {
    local pasta="${1-}" arquivo
    [[ -n "$pasta" ]] && pasta="$(dirname -- "$pasta")/"

    arquivo=$(_yad --file --title="PokéSecurity — Escolha a wordlist" --width=700 --height=450 \
        --filename="$pasta" \
        --file-filter="Listas de texto | *.txt *.lst" \
        --file-filter="Todos os arquivos | *") || return 1

    printf '%s\n' "$arquivo"
}

# -----------------------------------------------------------------------------
# mostrar_informacoes ARQUIVO_WORDLIST TOTAL_DE_PALAVRAS
#   TELA 4 — Informações e orientações (texto rolável).
# -----------------------------------------------------------------------------
mostrar_informacoes() {
    local arquivo="${1-}" total="${2-0}" texto

    read -r -d '' texto <<'EOF'
POKÉSECURITY — Central de Segurança da Liga Pokémon

O QUE O PROGRAMA FAZ
 • Gera 3 senhas aleatórias de acordo com a sua configuração.
 • Compara cada senha com uma lista de senhas fracas (wordlist), tudo OFFLINE.
 • Percebe disfarces "hacker" (leetspeak): p4t0 = pato, p1k4chu = pikachu.
 • Atribui insígnias e uma classificação a cada senha.

LEETSPEAK RECONHECIDO
   0=o  1=i  3=e  4=a  5=s  7=t  @=a  $=s  !=i
 (maiúsculas e minúsculas são tratadas como iguais)

INSÍGNIAS
 🪨 Rocha     tem o tamanho configurado
 💧 Cascata   usa 2 ou mais categorias de caracteres
 ⚡ Trovão    nenhuma palavra fraca encontrada na lista
 🌈 Arco-Íris todos os critérios + quantidades mínimas atendidas

CLASSIFICAÇÃO
 🚨 Reprovada      está na lista (mesmo disfarçada) ou usa só 1 categoria
 ⚠️ Em observação contém uma palavra fraca dentro dela, ou não conquistou o Arco-Íris
 ✅ Aprovada       conquistou o Arco-Íris (política local do exercício)

ORIENTAÇÕES
 • Prefira senhas longas e únicas para cada serviço.
 • Nunca use nomes de Pokémon, datas ou sequências (123456) como senha.
 • Use um gerenciador de senhas para guardá-las.
 • Na auditoria manual, use apenas senhas de TESTE.

AVISO
 As insígnias e classificações são critérios didáticos. NÃO representam uma
 certificação real de segurança.
EOF

    texto+=$'\n\n'"WORDLIST EM USO"$'\n'" • Arquivo: ${arquivo}"$'\n'" • Palavras carregadas: ${total}"

    printf '%s\n' "$texto" | _yad --text-info --wrap --title="PokéSecurity — Informações" \
        --width=680 --height=620 --button="Entendi:0"
}
