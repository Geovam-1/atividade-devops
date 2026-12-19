# Diagnóstico

<!-- Preencha cada seção abaixo. Não renomeie nem remova os títulos: a correção é automática
     e procura exatamente estes títulos. Comentários como este são ignorados. -->

## Agente e modelo

OpenCode, modelo `opencode/big-pickle`.

## Trecho do log entregue ao agente

```text
=================================== FAILURES ===================================
________________ test_pedido_feito_a_noite_conta_no_dia_da_loja ________________

    def test_pedido_feito_a_noite_conta_no_dia_da_loja():
        # Pedido feito às 22h30 do dia 1º de março no horário da loja.
        pedidos = [{"criado_em": instante(2026, 3, 2, 1, 30), "valor_centavos": 4990}]
>       assert vendas_por_dia(pedidos) == {"2026-03-01": 4990}
E       AssertionError: assert {'2026-03-02': 4990} == {'2026-03-01': 4990}
E
E         Left contains 1 more item:
E         {'2026-03-02': 4990}
E         Right contains 1 more item:
E         {'2026-03-01': 4990}
tests/test_relatorio.py:22: AssertionError
========================= 1 failed, 6 passed in 0.04s ==========================
```

## Causa apontada pelo agente

`data_do_pedido` chamava `datetime.fromtimestamp(criado_em)` sem informar o fuso. Assim, a data
do relatório dependia do fuso horário da máquina que executava o código. O pedido foi gravado
como `2026-03-02 01:30 UTC`, que no horário da loja (Campina Grande, UTC-3) é `2026-03-01 22:30`.
Na máquina de desenvolvimento (UTC-3) o teste passava; no runner do GitHub (UTC) a conversão
ingênua devolvia `2026-03-02`, causando a falha.

## A causa estava certa?

Sim. Verifiquei reproduzindo localmente: `TZ=UTC python -m pytest` falhou exatamente como no log
(`{'2026-03-02': 4990}`), enquanto `TZ=America/Sao_Paulo python -m pytest` passou com 7 testes.
Ou seja, o resultado mudava apenas com o fuso do ambiente, sem nenhuma mudança de código.

## Correção aplicada

Em `loja/relatorio.py`, a conversão agora é explícita e ancorada no fuso da loja:
`FUSO_DA_LOJA = ZoneInfo("America/Sao_Paulo")` e
`datetime.fromtimestamp(criado_em, tz=FUSO_DA_LOJA)`. O resultado passou a ser independente do
fuso da máquina. Como `zoneinfo` lê a base `tzdata`, o pacote foi declarado em `requirements.txt`
e instalado no `Dockerfile` para que a imagem também tenha os dados de fuso.

Recusei alternativas que apenas esconderiam o problema: definir `TZ` no workflow de CI, alterar
`tests/`, converter um `datetime` ingênuo com `.astimezone()` ou usar `.replace(tzinfo=...)`
(isso só relabela o horário, sem converter o instante). Nenhum arquivo de `tests/` foi modificado.
