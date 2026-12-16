INS_TAMANHO_POLITICA_MANUAL=8

contar_classe() {
    local senha="${1-}" classe="${2-}" restante

    case "$classe" in
        min) restante="${senha//[^[:lower:]]/}" ;;
        mai) restante="${senha//[^[:upper:]]/}" ;;
        num) restante="${senha//[^[:digit:]]/}" ;;
        esp) restante="${senha//[[:alnum:]]/}"  ;;
        *)   _erro "contar_classe: classe inválida '$classe'"; return 1 ;;
    esac
    printf '%s\n' "${#restante}"
}

contar_categorias_presentes() {
    local senha="${1-}" classe total=0

    for classe in min mai num esp; do
        if (( $(contar_classe "$senha" "$classe") > 0 )); then
            total=$((total + 1))
        fi
    done
    printf '%s\n' "$total"
}

atende_quantidades_minimas() {
    local senha="${1-}"
    shift
    local -a classes=(min mai num esp)
    local -a minimos=("$@")
    local i qtd

    if (( ${#minimos[@]} != 4 )); then
        _erro "atende_quantidades_minimas: esperadas 4 quantidades."
        return 2
    fi

    for i in 0 1 2 3; do
        qtd=$(contar_classe "$senha" "${classes[i]}")
        (( qtd >= 10#${minimos[i]:-0} )) || return 1
    done
    return 0
}

calcular_insignias() {
    if (( $# != 7 )); then
        _erro "calcular_insignias: esperados 7 argumentos, recebidos $#."
        return 1
    fi

    local senha="$1" tamanho="$2" tipo="$3"
    shift 3
    local rocha=0 cascata=0 trovao=0
    local -a insignias=()

    (( ${#senha} >= 10#$tamanho ))                              && rocha=1
    (( $(contar_categorias_presentes "$senha") >= 2 ))          && cascata=1
    [[ "$tipo" == "nenhuma" ]]                                  && trovao=1

    (( rocha ))   && insignias+=(rocha)
    (( cascata )) && insignias+=(cascata)
    (( trovao ))  && insignias+=(trovao)

    if (( rocha && cascata && trovao )) && atende_quantidades_minimas "$senha" "$@"; then
        insignias+=(arcoiris)
    fi

    printf '%s\n' "${insignias[*]}"
}

rotulo_insignia() {
    case "${1-}" in
        rocha)    printf '🪨 Rocha'      ;;
        cascata)  printf '💧 Cascata'    ;;
        trovao)   printf '⚡ Trovão'     ;;
        arcoiris) printf '🌈 Arco-Íris'  ;;
        *)        return 1 ;;
    esac
}

classificar_senha() {
    local tipo="${1-}"
    local insignias=" ${2-} "

    if [[ "$tipo" == "dicionario" || "$tipo" == "leetspeak" ]]; then
        printf 'reprovada\n'
    elif [[ "$insignias" != *" cascata "* ]]; then
        printf 'reprovada\n'
    elif [[ "$insignias" == *" arcoiris "* ]]; then
        printf 'aprovada\n'
    else
        printf 'observacao\n'
    fi
}
