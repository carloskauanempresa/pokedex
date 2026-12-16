DIR_TESTES="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(dirname -- "$DIR_TESTES")"

source "$RAIZ/lib/validacao.sh"
source "$RAIZ/lib/gerador.sh"
source "$RAIZ/lib/dicionario.sh"
source "$RAIZ/lib/insignias.sh"

TOTAL=0
FALHAS=0

_ok()    { TOTAL=$((TOTAL + 1)); printf '  ✔ %s\n' "$1"; }
_falha() { TOTAL=$((TOTAL + 1)); FALHAS=$((FALHAS + 1)); printf '  ✘ %s\n' "$1"; }

assert_igual() {
    if [[ "$2" == "$3" ]]; then
        _ok "$1"
    else
        _falha "$1"
        printf '      esperado: [%s]\n      obtido:   [%s]\n' "$2" "$3"
    fi
}

assert_sucesso() {
    local desc="$1"; shift
    if "$@" >/dev/null 2>&1; then _ok "$desc"; else _falha "$desc (deveria ter sucesso)"; fi
}

assert_falha() {
    local desc="$1"; shift
    if "$@" >/dev/null 2>&1; then _falha "$desc (deveria falhar)"; else _ok "$desc"; fi
}

# ------------------------------- Testes --------------------------------------

testar_validacao() {
    echo "== validacao.sh"
    assert_falha   "tamanho 5 é rejeitado"            validar_tamanho 5
    assert_sucesso "tamanho 6 é aceito"               validar_tamanho 6
    assert_sucesso "tamanho 18 é aceito"              validar_tamanho 18
    assert_falha   "tamanho 19 é rejeitado"           validar_tamanho 19
    assert_falha   "tamanho 'abc' é rejeitado"        validar_tamanho abc
    assert_falha   "tamanho vazio é rejeitado"        validar_tamanho ""
    assert_sucesso "tamanho '08' não vira octal"      validar_tamanho 08

    assert_falha   "nenhuma categoria é rejeitada"    validar_categorias 0 0 0 0
    assert_sucesso "uma categoria basta"              validar_categorias 0 0 1 0
    assert_falha   "flag inválida é rejeitada"        validar_categorias 1 2 0 0

    assert_sucesso "exemplo do enunciado (12; 2 2 2 1)" \
        validar_quantidades_minimas 12 1 1 1 1 2 2 2 1
    assert_falha   "soma dos mínimos > tamanho" \
        validar_quantidades_minimas 6 1 1 1 1 2 2 2 1
    assert_falha   "mínimo em categoria desabilitada" \
        validar_quantidades_minimas 12 1 0 1 1 2 1 2 1
    assert_sucesso "categoria desabilitada com mínimo 0" \
        validar_quantidades_minimas 12 1 0 1 1 2 0 2 1
    assert_falha   "quantidade não numérica" \
        validar_quantidades_minimas 12 1 1 1 1 2 x 2 1

    assert_sucesso "configuração completa válida"     validar_configuracao_senha 12 1 1 1 1 2 2 2 1
    assert_falha   "configuração com poucos argumentos" validar_configuracao_senha 12 1 1

    assert_sucesso "treinador válido"                 validar_treinador "Ash" "Pikachu" ""
    assert_falha   "nome vazio"                       validar_treinador "" "Pikachu" ""
    assert_falha   "pokémon vazio"                    validar_treinador "Ash" "" ""
    assert_falha   "campo com '|' (extra preenchido)" validar_treinador "Ash" "Pikachu" "x"

    assert_igual   "aparar_espacos" "Ash Ketchum" "$(aparar_espacos '   Ash Ketchum  ')"
}

testar_gerador() {
    echo "== gerador.sh"
    local i senha ok_tam=1 ok_min=1 ok_alfabeto=1

    for i in $(seq 1 15); do
        senha=$(gerar_senha 12 1 1 1 1 2 2 2 1)
        (( ${#senha} == 12 )) || ok_tam=0
        (( $(contar_classe "$senha" min) >= 2 )) || ok_min=0
        (( $(contar_classe "$senha" mai) >= 2 )) || ok_min=0
        (( $(contar_classe "$senha" num) >= 2 )) || ok_min=0
        (( $(contar_classe "$senha" esp) >= 1 )) || ok_min=0
    done
    assert_igual "15 senhas com exatamente 12 caracteres"  1 "$ok_tam"
    assert_igual "15 senhas respeitam todos os mínimos"    1 "$ok_min"

    for i in $(seq 1 15); do
        senha=$(gerar_senha 10 1 0 1 0 3 0 3 0)
        [[ "$senha" =~ ^[a-z0-9]{10}$ ]] || ok_alfabeto=0
    done
    assert_igual "categorias desabilitadas nunca aparecem" 1 "$ok_alfabeto"

    senha=$(gerar_senha 6 1 1 1 1 2 2 1 1)
    assert_igual "mínimos = tamanho gera 6 caracteres" 6 "${#senha}"
    assert_igual "  ... com 2 minúsculas" 2 "$(contar_classe "$senha" min)"
    assert_igual "  ... com 2 maiúsculas" 2 "$(contar_classe "$senha" mai)"
    assert_igual "  ... com 1 número"     1 "$(contar_classe "$senha" num)"
    assert_igual "  ... com 1 especial"   1 "$(contar_classe "$senha" esp)"

    assert_falha "configuração inválida não gera senha" gerar_senha 6 1 1 1 1 3 3 3 3

    local -a tres=()
    mapfile -t tres < <(gerar_tres_senhas 12 1 1 1 1 2 2 2 1)
    assert_igual "gerar_tres_senhas devolve 3 linhas" 3 "${#tres[@]}"
    assert_igual "as 3 senhas são diferentes" 3 "$(printf '%s\n' "${tres[@]}" | sort -u | wc -l)"

    assert_igual "conjunto só com números" "0123456789" "$(montar_conjunto_caracteres 0 0 1 0)"
    assert_falha "conjunto sem categorias falha"        montar_conjunto_caracteres 0 0 0 0
}

testar_dicionario() {
    echo "== dicionario.sh"
    local lista
    lista=$(mktemp)
    printf '%s\r\n' "# comentário" "pato" "Pikachu" "charmander" "pokemon" "123456" "password" "ash" >"$lista"
    printf '\n   \n' >>"$lista"

    assert_igual "normaliza P4T0"          "pato"       "$(normalizar_texto 'P4T0')"
    assert_igual "normaliza p1k4chu"       "pikachu"    "$(normalizar_texto 'p1k4chu')"
    assert_igual "normaliza Ch4rm4nd3r"    "charmander" "$(normalizar_texto 'Ch4rm4nd3r')"
    assert_igual "normaliza p0k3m0n"       "pokemon"    "$(normalizar_texto 'p0k3m0n')"
    assert_igual "normaliza P@ssw0rd"      "password"   "$(normalizar_texto 'P@ssw0rd')"
    assert_igual "normaliza todos os símbolos" "oieastasi" "$(normalizar_texto '013457@$!')"
    assert_igual "normaliza via stdin"     "pato"       "$(printf 'P4T0\n' | normalizar_texto)"

    assert_falha "auditar sem dicionário carregado falha" auditar_senha "qualquer"

    carregar_dicionario "$lista"
    assert_igual "carrega 7 palavras (ignora comentário, vazias e \\r)" 7 "${#DIC_BRUTO[@]}"
    assert_falha "arquivo inexistente falha"  carregar_dicionario "/nao/existe.txt"
    assert_igual "lista antiga continua após falha" 7 "${#DIC_BRUTO[@]}"

    assert_igual "dicionário direto (maiúsculas ignoradas)" "dicionario|pikachu"   "$(auditar_senha 'PIKACHU')"
    assert_igual "leetspeak p4t0"                           "leetspeak|pato"       "$(auditar_senha 'p4t0')"
    assert_igual "leetspeak P4T0 (maiúsculas)"              "leetspeak|pato"       "$(auditar_senha 'P4T0')"
    assert_igual "leetspeak Ch4rm4nd3r"                     "leetspeak|charmander" "$(auditar_senha 'Ch4rm4nd3r')"
    assert_igual "leetspeak P@ssw0rd"                       "leetspeak|password"   "$(auditar_senha 'P@ssw0rd')"
    assert_igual "embutida pikachu2026"                     "embutida|pikachu"     "$(auditar_senha 'pikachu2026')"
    assert_igual "embutida com leetspeak xx_p1k4chu_xx"     "embutida|pikachu"     "$(auditar_senha 'xx_p1k4chu_xx')"
    assert_igual "senha forte não é encontrada"             "nenhuma|"             "$(auditar_senha 'xK9#mQ2$vL7!')"
    assert_igual "palavra curta (ash) não vale como embutida" "nenhuma|"           "$(auditar_senha 'zzashzz')"
    assert_igual "palavra curta exata ainda é pega (ash)"   "dicionario|ash"       "$(auditar_senha 'ASH')"

    assert_falha "verificar_dicionario: não achou => 1" verificar_dicionario "zzzzzz"
    assert_falha "senha vazia é erro" auditar_senha ""

    rm -f "$lista"
}

testar_insignias() {
    echo "== insignias.sh"
    local s='aB3$xY9#kL2!'

    assert_igual "contar minúsculas"  3 "$(contar_classe "$s" min)"
    assert_igual "contar maiúsculas"  3 "$(contar_classe "$s" mai)"
    assert_igual "contar números"     3 "$(contar_classe "$s" num)"
    assert_igual "contar especiais"   3 "$(contar_classe "$s" esp)"
    assert_igual "4 categorias presentes"      4 "$(contar_categorias_presentes "$s")"
    assert_igual "1 categoria presente"        1 "$(contar_categorias_presentes 'abcdefgh')"

    assert_igual "senha forte: todas as insígnias" \
        "rocha cascata trovao arcoiris" "$(calcular_insignias "$s" 12 nenhuma 2 2 2 1)"
    assert_igual "senha no dicionário perde Trovão e Arco-Íris" \
        "rocha cascata" "$(calcular_insignias "$s" 12 dicionario 2 2 2 1)"
    assert_igual "mínimos não atendidos: sem Arco-Íris" \
        "rocha cascata trovao" "$(calcular_insignias "$s" 12 nenhuma 5 2 2 1)"
    assert_igual "senha curta perde Rocha" \
        "cascata trovao" "$(calcular_insignias 'aB3$' 12 nenhuma 0 0 0 0)"

    assert_igual "classe: aprovada"   aprovada   "$(classificar_senha nenhuma 'rocha cascata trovao arcoiris')"
    assert_igual "classe: observação (palavra embutida)" observacao "$(classificar_senha embutida 'rocha cascata')"
    assert_igual "classe: observação (sem arco-íris)"    observacao "$(classificar_senha nenhuma 'rocha cascata trovao')"
    assert_igual "classe: reprovada (dicionário)"        reprovada  "$(classificar_senha dicionario 'rocha cascata')"
    assert_igual "classe: reprovada (leetspeak)"         reprovada  "$(classificar_senha leetspeak 'rocha cascata')"
    assert_igual "classe: reprovada (1 categoria)"       reprovada  "$(classificar_senha nenhuma 'rocha trovao')"

    assert_igual "rótulo trovão" "⚡ Trovão" "$(rotulo_insignia trovao)"
    assert_falha "rótulo inválido falha" rotulo_insignia banana
}

testar_validacao
testar_gerador
testar_dicionario
testar_insignias

echo
echo "Resultado: $((TOTAL - FALHAS))/$TOTAL testes passaram."
(( FALHAS == 0 ))
