GER_MINUSCULAS='abcdefghijklmnopqrstuvwxyz'
GER_MAIUSCULAS='ABCDEFGHIJKLMNOPQRSTUVWXYZ'
GER_NUMEROS='0123456789'
GER_ESPECIAIS='!@#$%&*?+_='

montar_conjunto_caracteres() {
    if (( $# != 4 )); then
        _erro "montar_conjunto_caracteres: esperados 4 argumentos, recebidos $#."
        return 1
    fi

    local conjunto=""
    [[ "$1" == "1" ]] && conjunto+="$GER_MINUSCULAS"
    [[ "$2" == "1" ]] && conjunto+="$GER_MAIUSCULAS"
    [[ "$3" == "1" ]] && conjunto+="$GER_NUMEROS"
    [[ "$4" == "1" ]] && conjunto+="$GER_ESPECIAIS"

    if [[ -z "$conjunto" ]]; then
        _erro "Nenhuma categoria de caracteres habilitada."
        return 1
    fi
    printf '%s' "$conjunto"
}

_sortear_do_conjunto() {
    local conjunto="${1-}" quantidade="${2-}"

    [[ -n "$conjunto" ]]              || return 1
    [[ "$quantidade" =~ ^[0-9]+$ ]]   || return 1
    (( quantidade > 0 ))              || return 0

    printf '%s' "$conjunto" | fold -w1 | shuf --repeat --head-count="$quantidade"
}

gerar_senha() {
    validar_configuracao_senha "$@" || return 1

    local tamanho=$((10#$1))
    local -a flags=("${@:2:4}")
    local -a minimos=("${@:6:4}")
    local -a conjuntos=("$GER_MINUSCULAS" "$GER_MAIUSCULAS" "$GER_NUMEROS" "$GER_ESPECIAIS")
    local sorteados="" soma=0 i qtd pool restantes

    pool=$(montar_conjunto_caracteres "${flags[@]}") || return 1

    for i in 0 1 2 3; do
        qtd=$((10#${minimos[i]}))
        if [[ "${flags[i]}" == "1" ]] && (( qtd > 0 )); then
            sorteados+="$(_sortear_do_conjunto "${conjuntos[i]}" "$qtd")"$'\n'
            soma=$((soma + qtd))
        fi
    done

    restantes=$((tamanho - soma))
    if (( restantes > 0 )); then
        sorteados+="$(_sortear_do_conjunto "$pool" "$restantes")"$'\n'
    fi

    printf '%s' "$sorteados" | shuf | tr -d '\n'
    printf '\n'
}

gerar_tres_senhas() {
    local -a senhas=()
    local senha existente repetida tentativas=0

    while (( ${#senhas[@]} < 3 )); do
        if (( ++tentativas > 50 )); then
            _erro "Não foi possível gerar 3 senhas diferentes com esta configuração."
            return 1
        fi

        senha=$(gerar_senha "$@") || return 1

        repetida=0
        for existente in "${senhas[@]}"; do
            [[ "$existente" == "$senha" ]] && repetida=1
        done
        (( repetida )) || senhas+=("$senha")
    done

    printf '%s\n' "${senhas[@]}"
}
