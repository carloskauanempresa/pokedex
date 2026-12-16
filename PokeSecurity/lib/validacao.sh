TAMANHO_MIN_SENHA=6
TAMANHO_MAX_SENHA=18

NOMES_CATEGORIAS=("letras minúsculas" "letras maiúsculas" "números" "caracteres especiais")

# -----------------------------------------------------------------------------
# _erro MENSAGEM...
#   Escreve a mensagem no stderr e retorna 1. O "_" no início indica que é uma
#   função interna (de uso apenas dentro das bibliotecas).
# -----------------------------------------------------------------------------
_erro() {
    printf '%s\n' "$*" >&2
    return 1
}

# -----------------------------------------------------------------------------
# aparar_espacos TEXTO
#   Remove espaços do começo e do fim do texto (usa só recursos do próprio Bash).
# -----------------------------------------------------------------------------
aparar_espacos() {
    local texto="${1-}"
    texto="${texto#"${texto%%[![:space:]]*}"}"
    texto="${texto%"${texto##*[![:space:]]}"}"
    printf '%s' "$texto"
}

# -----------------------------------------------------------------------------
# validar_tamanho TAMANHO
#   O tamanho precisa ser um inteiro entre TAMANHO_MIN_SENHA e TAMANHO_MAX_SENHA.
# -----------------------------------------------------------------------------
validar_tamanho() {
    local tamanho="${1-}"

    if [[ ! "$tamanho" =~ ^[0-9]+$ ]]; then
        _erro "O tamanho da senha deve ser um número inteiro."
        return 1
    fi

    local valor=$((10#$tamanho))
    if (( valor < TAMANHO_MIN_SENHA || valor > TAMANHO_MAX_SENHA )); then
        _erro "O tamanho da senha deve estar entre $TAMANHO_MIN_SENHA e $TAMANHO_MAX_SENHA (você informou $valor)."
        return 1
    fi
}

# -----------------------------------------------------------------------------
# validar_categorias USA_MIN USA_MAI USA_NUM USA_ESP
#   Cada argumento é 1 (categoria habilitada) ou 0 (desabilitada).
#   Pelo menos uma categoria precisa estar habilitada.
# -----------------------------------------------------------------------------
validar_categorias() {
    if (( $# != 4 )); then
        _erro "validar_categorias: esperados 4 argumentos, recebidos $#."
        return 1
    fi

    local flag selecionadas=0
    for flag in "$@"; do
        if [[ "$flag" != "0" && "$flag" != "1" ]]; then
            _erro "Valor de categoria inválido: '$flag' (use 0 ou 1)."
            return 1
        fi
        selecionadas=$((selecionadas + flag))
    done

    if (( selecionadas < 1 )); then
        _erro "Selecione pelo menos uma categoria de caracteres."
        return 1
    fi
}

# -----------------------------------------------------------------------------
# validar_quantidades_minimas TAMANHO F1 F2 F3 F4 Q1 Q2 Q3 Q4
#   F = flags das categorias (1/0), Q = quantidades mínimas de cada categoria.
#   Regras: - cada Q é um inteiro >= 0
#           - categoria desabilitada não pode ter mínimo > 0
#           - a soma dos mínimos não pode passar do tamanho da senha
# -----------------------------------------------------------------------------
validar_quantidades_minimas() {
    if (( $# != 9 )); then
        _erro "validar_quantidades_minimas: esperados 9 argumentos, recebidos $#."
        return 1
    fi

    local tamanho="$1"
    local -a flags=("${@:2:4}")
    local -a quantidades=("${@:6:4}")
    local i qtd soma=0

    if [[ ! "$tamanho" =~ ^[0-9]+$ ]]; then
        _erro "O tamanho da senha deve ser um número inteiro."
        return 1
    fi

    for i in 0 1 2 3; do
        qtd="${quantidades[i]}"
        if [[ ! "$qtd" =~ ^[0-9]+$ ]]; then
            _erro "A quantidade mínima de ${NOMES_CATEGORIAS[i]} deve ser um número inteiro (0 ou mais)."
            return 1
        fi
        qtd=$((10#$qtd))

        if [[ "${flags[i]}" != "1" ]] && (( qtd > 0 )); then
            _erro "Não é permitido informar quantidade mínima para ${NOMES_CATEGORIAS[i]}: a categoria está desabilitada."
            return 1
        fi
        soma=$((soma + qtd))
    done

    if (( soma > 10#$tamanho )); then
        _erro "A soma das quantidades mínimas ($soma) ultrapassa o tamanho da senha ($((10#$tamanho)))."
        return 1
    fi
}

# -----------------------------------------------------------------------------
# validar_configuracao_senha TAMANHO F1 F2 F3 F4 Q1 Q2 Q3 Q4
#   Junta as três validações acima. Para quem chama, é um único "sim/não".
# -----------------------------------------------------------------------------
validar_configuracao_senha() {
    if (( $# != 9 )); then
        _erro "validar_configuracao_senha: esperados 9 argumentos, recebidos $#."
        return 1
    fi
    validar_tamanho "$1"                || return 1
    validar_categorias "${@:2:4}"       || return 1
    validar_quantidades_minimas "$@"    || return 1
}

# -----------------------------------------------------------------------------
# validar_treinador NOME POKEMON [EXTRA]
#   Campos obrigatórios da tela de identidade. EXTRA só é preenchido quando o
#   usuário digitou o caractere "|" (que o YAD usa como separador de campos).
# -----------------------------------------------------------------------------
validar_treinador() {
    local nome="${1-}" pokemon="${2-}" extra="${3-}"

    if [[ -n "$extra" ]]; then
        _erro "O caractere '|' não é permitido nos campos."
        return 1
    fi
    if [[ -z "$nome" ]]; then
        _erro "Informe seu nome ou apelido de treinador."
        return 1
    fi
    if [[ -z "$pokemon" ]]; then
        _erro "Escolha (ou digite) o seu Pokémon inicial favorito."
        return 1
    fi
    if (( ${#nome} > 30 || ${#pokemon} > 30 )); then
        _erro "Use no máximo 30 caracteres em cada campo."
        return 1
    fi
}

# -----------------------------------------------------------------------------
# validar_arquivo_legivel CAMINHO
#   Confere se o arquivo existe, é comum, é legível e não está vazio.
# -----------------------------------------------------------------------------
validar_arquivo_legivel() {
    local arquivo="${1-}"

    [[ -n "$arquivo" ]] || { _erro "Nenhum arquivo foi informado.";                 return 1; }
    [[ -e "$arquivo" ]] || { _erro "Arquivo não encontrado: $arquivo";              return 1; }
    [[ -f "$arquivo" ]] || { _erro "Não é um arquivo comum: $arquivo";              return 1; }
    [[ -r "$arquivo" ]] || { _erro "Sem permissão de leitura: $arquivo";            return 1; }
    [[ -s "$arquivo" ]] || { _erro "O arquivo está vazio: $arquivo";                return 1; }
}

# -----------------------------------------------------------------------------
# verificar_dependencias
#   Confere se tudo o que o programa precisa está instalado.
# -----------------------------------------------------------------------------
verificar_dependencias() {
    local cmd
    local -a faltando=()

    for cmd in yad shuf fold od tr sed; do
        command -v "$cmd" >/dev/null 2>&1 || faltando+=("$cmd")
    done

    if (( ${#faltando[@]} > 0 )); then
        _erro "Dependências ausentes: ${faltando[*]}"
        _erro "No Ubuntu/Debian instale com: sudo apt install yad coreutils sed"
        return 1
    fi

    if (( BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 3) )); then
        _erro "É necessário Bash 4.3 ou superior (versão atual: $BASH_VERSION)."
        return 1
    fi

    if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
        _erro "Nenhum ambiente gráfico detectado (DISPLAY e WAYLAND_DISPLAY estão vazios)."
        return 1
    fi
}
