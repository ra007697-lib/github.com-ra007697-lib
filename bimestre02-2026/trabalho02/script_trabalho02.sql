/*
 TRABALHO PRÁTICO 02 - Funções - Gestão de Banco de Dados (PostgreSQL)
 TEMA: Livraria
 Aluno: <SEU NOME E SOBRENOME>        RA: ra00XXXX

 Pré-requisito: executar antes o script_trabalho01.sql.
*/

-- Marca as vendas que já tiveram baixa de estoque (usada na função 3)
ALTER TABLE vendas ADD COLUMN IF NOT EXISTS estoque_baixado BOOLEAN NOT NULL DEFAULT FALSE;


-- FUNÇÃO 1: situação de estoque de um livro (esgotado, baixo ou normal)
CREATE OR REPLACE FUNCTION fn_situacao_estoque(p_id_livro INT)
RETURNS TEXT AS $$
DECLARE
    v_titulo  TEXT;
    v_estoque INTEGER;
BEGIN
    SELECT titulo, estoque
      INTO v_titulo, v_estoque
      FROM livros
     WHERE id_livro = p_id_livro;

    IF NOT FOUND THEN
        RETURN 'Livro não encontrado!';
    END IF;

    IF v_estoque = 0 THEN
        RETURN v_titulo || ' - ESGOTADO';
    ELSIF v_estoque <= 10 THEN
        RETURN v_titulo || ' - Estoque baixo (' || v_estoque || ' un.)';
    ELSE
        RETURN v_titulo || ' - Estoque normal (' || v_estoque || ' un.)';
    END IF;
END;
$$ LANGUAGE plpgsql;

SELECT fn_situacao_estoque(1);
SELECT fn_situacao_estoque(10);
SELECT fn_situacao_estoque(99);
SELECT l.isbn, fn_situacao_estoque(l.id_livro) AS situacao
FROM livros l
ORDER BY l.id_livro;


-- FUNÇÃO 2: valor total de uma venda (retorna 0.00 se não houver itens)
CREATE OR REPLACE FUNCTION fn_total_venda(p_id_venda INT)
RETURNS NUMERIC(10, 2) AS $$
DECLARE
    v_total NUMERIC(10, 2);
BEGIN
    SELECT SUM(quantidade * preco_unitario)
      INTO v_total
      FROM itens_venda
     WHERE id_venda = p_id_venda;

    RETURN COALESCE(v_total, 0.00);
END;
$$ LANGUAGE plpgsql;

SELECT fn_total_venda(1);
SELECT fn_total_venda(99);
SELECT v.id_venda, c.nome AS cliente, v.status, fn_total_venda(v.id_venda) AS total
FROM vendas v
JOIN clientes c ON c.id_cliente = v.id_cliente
ORDER BY v.id_venda;


-- FUNÇÃO 3: baixa o estoque das vendas concluídas do período (em lote).
-- Ignora a venda se faltar estoque e retorna quantas vendas foram processadas.
CREATE OR REPLACE FUNCTION fn_baixar_estoque_vendas(p_data_ini TIMESTAMP, p_data_fim TIMESTAMP)
RETURNS INTEGER AS $$
DECLARE
    reg_venda     RECORD;
    reg_item      RECORD;
    v_processadas INTEGER := 0;
    cr_itens CURSOR (p_id_venda INTEGER) IS
        SELECT id_livro, quantidade
          FROM itens_venda
         WHERE id_venda = p_id_venda;
BEGIN
    FOR reg_venda IN
        SELECT id_venda
          FROM vendas
         WHERE data_venda >= p_data_ini
           AND data_venda <= p_data_fim
           AND status = 'CONCLUIDA'
           AND estoque_baixado IS FALSE
         ORDER BY id_venda
    LOOP
        IF EXISTS (SELECT 1
                     FROM itens_venda iv
                     JOIN livros l ON l.id_livro = iv.id_livro
                    WHERE iv.id_venda = reg_venda.id_venda
                      AND l.estoque < iv.quantidade) THEN
            RAISE NOTICE 'Venda % ignorada: estoque insuficiente.', reg_venda.id_venda;
            CONTINUE;
        END IF;

        FOR reg_item IN cr_itens(reg_venda.id_venda) LOOP
            UPDATE livros
               SET estoque = estoque - reg_item.quantidade
             WHERE id_livro = reg_item.id_livro;
        END LOOP;

        UPDATE vendas
           SET estoque_baixado = TRUE
         WHERE id_venda = reg_venda.id_venda;

        v_processadas := v_processadas + 1;
    END LOOP;

    RETURN v_processadas;
END;
$$ LANGUAGE plpgsql;

SELECT id_livro, titulo, estoque FROM livros ORDER BY id_livro;
SELECT fn_baixar_estoque_vendas('2026-09-01 00:00:00', '2026-10-31 23:59:59');
SELECT id_livro, titulo, estoque FROM livros ORDER BY id_livro;
SELECT id_venda, status, estoque_baixado FROM vendas ORDER BY id_venda;


-- FUNÇÃO 4: ranking dos vendedores ativos no período (vendas concluídas e total vendido)
CREATE OR REPLACE FUNCTION fn_ranking_vendedores(p_data_ini DATE, p_data_fim DATE)
RETURNS TABLE (
    out_vendedor      VARCHAR,
    out_qtd_vendas    BIGINT,
    out_total_vendido NUMERIC(12, 2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT f.nome::VARCHAR,
           COUNT(v.id_venda),
           COALESCE(SUM(fn_total_venda(v.id_venda)), 0.00)::NUMERIC(12, 2)
      FROM funcionarios f
      LEFT JOIN vendas v
             ON v.id_funcionario = f.id_funcionario
            AND v.status = 'CONCLUIDA'
            AND v.data_venda::DATE BETWEEN p_data_ini AND p_data_fim
     WHERE f.cargo = 'VENDEDOR'
       AND f.ativo
     GROUP BY f.id_funcionario, f.nome
     ORDER BY 3 DESC, f.nome;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM fn_ranking_vendedores('2026-09-01', '2026-09-30');
SELECT * FROM fn_ranking_vendedores('2026-09-01', '2026-10-31');
