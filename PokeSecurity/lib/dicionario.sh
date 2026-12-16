DIC_BRUTO=()
DIC_NORMALIZADO=()

DIC_TAMANHO_MIN_EMBUTIDA=4

DIC_LEET_ORIGEM='013457@$!'
DIC_LEET_DESTINO='oieastasi'

_normalizar_fluxo() {
    tr '[:upper:]' '[:lower:]' | tr "$DIC_LEET_ORIGEM" "$DIC_LEET_DESTINO"
}

normalizar_texto() {
    if (( $# > 0 )); then
        printf '%s\n' "$1" | _normalizar_fluxo
    else
        _normalizar_fluxo
    fi
}

carregar_dicionario() {
    local arquivo="${1-}"
    validar_arquivo_legivel "$arquivo" || return 1

    local -a brutas=() normalizadas=()
    local linha

    while IFS=$' \t\r' read -r linha || [[ -n "$linha" ]]; do
        [[ -z "$linha" || "$linha" == \#* ]] && continue
        brutas+=("${linha,,}")
    done < "$arquivo"

    if (( ${#brutas[@]} == 0 )); then
        _erro "A lista '$arquivo' não contém nenhuma palavra utilizável."
        return 1
    fi


    mapfile -t normalizadas < <(printf '%s\n' "${brutas[@]}" | normalizar_texto)

    if (( ${#normalizadas[@]} != ${#brutas[@]} )); then
        _erro "Falha interna ao normalizar a lista de palavras."
        return 1
    fi

    DIC_BRUTO=("${brutas[@]}")
    DIC_NORMALIZADO=("${normalizadas[@]}")
}

_indice_na_lista() {
    local alvo="${1-}"
    local -n _lista_ref="$2"
    local i

    for i in "${!_lista_ref[@]}"; do
        if [[ "${_lista_ref[i]}" == "$alvo" ]]; then
            printf '%s\n' "$i"
            return 0
        fi
    done
    return 1
}

_dicionario_carregado() {
    (( ${#DIC_BRUTO[@]} > 0 ))
}

verificar_dicionario() {
    local senha="${1-}" indice
    [[ -n "$senha" ]] || return 2
    _dicionario_carregado || return 2

    indice=$(_indice_na_lista "${senha,,}" DIC_BRUTO) || return 1
    printf '%s\n' "${DIC_BRUTO[indice]}"
}

verificar_leetspeak() {
    local senha="${1-}" normalizada indice
    [[ -n "$senha" ]] || return 2
    _dicionario_carregado || return 2

    normalizada=$(normalizar_texto "$senha")
    indice=$(_indice_na_lista "$normalizada" DIC_NORMALIZADO) || return 1
    printf '%s\n' "${DIC_BRUTO[indice]}"
}

verificar_palavra_embutida() {
    local senha="${1-}" normalizada palavra i
    local melhor_indice=-1 melhor_tamanho=0
    [[ -n "$senha" ]] || return 2
    _dicionario_carregado || return 2

    normalizada=$(normalizar_texto "$senha")

    for i in "${!DIC_NORMALIZADO[@]}"; do
        palavra="${DIC_NORMALIZADO[i]}"
        (( ${#palavra} >= DIC_TAMANHO_MIN_EMBUTIDA )) || continue

        # *"$palavra"* = "contém a palavra" (aspas => comparação literal)
        if [[ "$normalizada" == *"$palavra"* ]] && (( ${#palavra} > melhor_tamanho )); then
            melhor_indice=$i
            melhor_tamanho=${#palavra}
        fi
    done

    (( melhor_indice >= 0 )) || return 1
    printf '%s\n' "${DIC_BRUTO[melhor_indice]}"
}

auditar_senha() {
    local senha="${1-}" palavra

    [[ -n "$senha" ]] || { _erro "auditar_senha: senha vazia."; return 2; }
    _dicionario_carregado || { _erro "auditar_senha: dicionário não carregado."; return 2; }

    if palavra=$(verificar_dicionario "$senha"); then
        printf 'dicionario|%s\n' "$palavra"
    elif palavra=$(verificar_leetspeak "$senha"); then
        printf 'leetspeak|%s\n' "$palavra"
    elif palavra=$(verificar_palavra_embutida "$senha"); then
        printf 'embutida|%s\n' "$palavra"
    else
        printf 'nenhuma|\n'
    fi
}
