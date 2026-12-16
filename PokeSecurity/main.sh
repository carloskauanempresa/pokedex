SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

for _modulo in validacao gerador dicionario insignias interface; do
    source "$SCRIPT_DIR/lib/${_modulo}.sh" || {
        echo "Erro: não foi possível carregar o módulo lib/${_modulo}.sh" >&2
        exit 1
    }
done
unset _modulo

ARQUIVO_WORDLIST="$SCRIPT_DIR/dados/wordlist.txt"
TREINADOR_NOME=""
TREINADOR_POKEMON=""

CONFIG_SENHA=(12 1 1 1 1 2 2 2 1)

LINHAS_RESULTADO=()
HA_ALERTA=0

uso() {
    cat <<EOF
Uso: ./main.sh [opções]

  -w, --wordlist ARQUIVO   usa ARQUIVO como dicionário (padrão: dados/wordlist.txt)
  -h, --help               mostra esta ajuda
EOF
}

processar_argumentos() {
    while (( $# > 0 )); do
        case "$1" in
            -w|--wordlist)
                if [[ -z "${2-}" ]]; then
                    echo "Erro: a opção $1 exige um arquivo." >&2
                    exit 1
                fi
                ARQUIVO_WORDLIST="$2"
                shift 2
                ;;
            -h|--help)
                uso
                exit 0
                ;;
            *)
                echo "Opção desconhecida: $1" >&2
                uso >&2
                exit 1
                ;;
        esac
    done
}

analisar_senha() {
    local senha="$1" tamanho="$2"
    shift 2
    local resultado tipo palavra insignias classe

    resultado=$(auditar_senha "$senha") || return 1
    IFS='|' read -r tipo palavra <<< "$resultado"

    insignias=$(calcular_insignias "$senha" "$tamanho" "$tipo" "$@")
    classe=$(classificar_senha "$tipo" "$insignias")

    [[ "$tipo" != "nenhuma" ]] && HA_ALERTA=1

    LINHAS_RESULTADO+=(
        "$senha"
        "$(formatar_insignias "$insignias")"
        "$(formatar_achado "$tipo" "$palavra")"
        "$(formatar_classificacao "$classe")"
    )
}

fluxo_identidade() {
    local resposta nome="" pokemon="" extra erro

    while true; do
        resposta=$(mostrar_formulario_treinador "$nome" "$pokemon") || return 1

        IFS='|' read -r nome pokemon extra <<< "$resposta"
        nome=$(aparar_espacos "$nome")
        pokemon=$(aparar_espacos "$pokemon")

        if erro=$(validar_treinador "$nome" "$pokemon" "$extra" 2>&1); then
            break
        fi
        mostrar_mensagem_erro "$erro"
    done

    TREINADOR_NOME="$nome"
    TREINADOR_POKEMON="$pokemon"
}

fluxo_gerar_senhas() {
    local -a senhas=() nova=()
    local resposta erro senha acao
    local reconfigurar=1

    while true; do
        if (( reconfigurar )); then
            resposta=$(mostrar_formulario_senha "${CONFIG_SENHA[@]}") || return 0
            IFS=';' read -r -a nova <<< "$resposta"
            CONFIG_SENHA=("${nova[@]}")

            if ! erro=$(validar_configuracao_senha "${CONFIG_SENHA[@]}" 2>&1); then
                mostrar_mensagem_erro "$erro"
                continue
            fi
            reconfigurar=0
        fi

        mapfile -t senhas < <(gerar_tres_senhas "${CONFIG_SENHA[@]}")
        if (( ${#senhas[@]} != 3 )); then
            mostrar_mensagem_erro "Não foi possível gerar as senhas com essa configuração."
            reconfigurar=1
            continue
        fi

        LINHAS_RESULTADO=()
        HA_ALERTA=0
        for senha in "${senhas[@]}"; do
            analisar_senha "$senha" "${CONFIG_SENHA[0]}" "${CONFIG_SENHA[@]:5:4}"
        done

        mostrar_resultados "geracao" "$HA_ALERTA" "${LINHAS_RESULTADO[@]}"
        acao=$?
        case "$acao" in
            10) ;;
            11) reconfigurar=1 ;;
            *)  return 0 ;;
        esac
    done
}

fluxo_auditar_manual() {
    local senha

    senha=$(pedir_senha_manual) || return 0
    if [[ -z "$senha" ]]; then
        mostrar_mensagem_erro "Digite uma senha de teste para auditar."
        return 0
    fi

    LINHAS_RESULTADO=()
    HA_ALERTA=0
    analisar_senha "$senha" "$INS_TAMANHO_POLITICA_MANUAL" 0 0 0 0
    mostrar_resultados "manual" "$HA_ALERTA" "${LINHAS_RESULTADO[@]}"
}

fluxo_trocar_wordlist() {
    local novo erro

    novo=$(escolher_arquivo_wordlist "$ARQUIVO_WORDLIST") || return 0

    if erro=$(validar_arquivo_legivel "$novo" 2>&1) && carregar_dicionario "$novo" 2>/dev/null; then
        ARQUIVO_WORDLIST="$novo"
        mostrar_mensagem_info "Wordlist carregada com sucesso!"$'\n'"${#DIC_BRUTO[@]} palavras em: ${novo}"
    else
        mostrar_mensagem_erro "${erro:-A lista escolhida não contém palavras utilizáveis.}"
    fi
}

main() {
    local erro opcao

    processar_argumentos "$@"
    verificar_dependencias || exit 1

    trap 'printf "\nAté logo, treinador!\n"; exit 0' INT TERM

    if ! erro=$(validar_arquivo_legivel "$ARQUIVO_WORDLIST" 2>&1); then
        mostrar_mensagem_erro "$erro"
        exit 1
    fi
    if ! carregar_dicionario "$ARQUIVO_WORDLIST" 2>/dev/null; then
        mostrar_mensagem_erro "A wordlist '${ARQUIVO_WORDLIST}' não contém palavras utilizáveis."
        exit 1
    fi

    if ! fluxo_identidade; then
        echo "Operação cancelada. Até a próxima, treinador!"
        exit 0
    fi
    mostrar_boas_vindas "$TREINADOR_NOME" "$TREINADOR_POKEMON"

    while true; do
        opcao=$(mostrar_menu_principal "$TREINADOR_NOME" "$TREINADOR_POKEMON")
        case "$opcao" in
            gerar)    fluxo_gerar_senhas ;;
            auditar)  fluxo_auditar_manual ;;
            wordlist) fluxo_trocar_wordlist ;;
            info)     mostrar_informacoes "$ARQUIVO_WORDLIST" "${#DIC_BRUTO[@]}" ;;
            *)        break ;;
        esac
    done

    echo "Até a próxima, ${TREINADOR_NOME}! Que o ${TREINADOR_POKEMON} proteja suas senhas. ⚡"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
