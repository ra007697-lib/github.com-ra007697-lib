-- Dados complementares: vendas recentes para a questão 8
UPDATE vendas SET data_venda = NOW() - INTERVAL '3 days'  WHERE id_venda = 9;
UPDATE vendas SET data_venda = NOW() - INTERVAL '10 days' WHERE id_venda = 5;


-- Questão 1: livros de Literatura Brasileira ou Infantojuvenil com preço a partir de R$ 50.
-- Sem os parênteses, o AND seria avaliado primeiro e traria todos os livros de
-- Literatura Brasileira, inclusive os abaixo de R$ 50.
SELECT l.titulo, c.nome AS categoria, l.preco
FROM livros l
JOIN categorias c ON c.id_categoria = l.id_categoria
WHERE (c.nome = 'Literatura Brasileira' OR c.nome = 'Infantojuvenil')
  AND l.preco >= 50;


-- Questão 2: autores estrangeiros sem ano de nascimento cadastrado.
SELECT nome, nacionalidade
FROM autores
WHERE NOT (nacionalidade = 'Brasileira')
  AND ano_nascimento IS NULL;


-- Questão 3: livros de R$ 40 a R$ 90 nas categorias Tecnologia, Fantasia ou Ficção Científica.
SELECT l.titulo, c.nome AS categoria, l.preco
FROM livros l
JOIN categorias c ON c.id_categoria = l.id_categoria
WHERE l.preco BETWEEN 40 AND 90
  AND c.nome IN ('Tecnologia', 'Fantasia', 'Ficção Científica');


-- Questão 4a: busca de livros com "breve" no título, sem diferenciar maiúsculas.
SELECT titulo, preco
FROM livros
WHERE titulo ILIKE '%breve%';


-- Questão 4b: livros cujo título tem exatamente 4 caracteres.
SELECT titulo, ano_publicacao
FROM livros
WHERE titulo LIKE '____';


-- Questão 5: simulação de reajuste de 7,5% no preço dos livros.
SELECT titulo,
       preco                     AS preco_original,
       ROUND(preco * 1.075, 2)   AS preco_arredondado,
       TRUNC(preco * 1.075, 2)   AS preco_truncado,
       CEIL(preco * 1.075)       AS preco_teto
FROM livros;


-- Questão 6a: divisão dos livros em lotes par e ímpar pelo código.
SELECT id_livro,
       titulo,
       CASE WHEN MOD(id_livro, 2) = 0 THEN 'Lote par' ELSE 'Lote ímpar' END AS lote
FROM livros;


-- Questão 6b: sorteio de um funcionário ativo.
SELECT id_funcionario, nome
FROM funcionarios
WHERE ativo
ORDER BY RANDOM()
LIMIT 1;


-- Questão 7: descrição do cliente, cidade em maiúsculas e domínio do e-mail.
SELECT CONCAT(nome, ' - ', cidade)  AS descricao,
       UPPER(cidade)                AS cidade_maiuscula,
       SPLIT_PART(email, '@', 2)    AS dominio_email
FROM clientes;


-- Questão 8: vendas dos últimos 30 dias com ano, mês, dia da semana e hora.
SELECT id_venda,
       EXTRACT(YEAR FROM data_venda)  AS ano,
       EXTRACT(MONTH FROM data_venda) AS mes,
       EXTRACT(DOW FROM data_venda)   AS dia_semana,
       EXTRACT(HOUR FROM data_venda)  AS hora
FROM vendas
WHERE data_venda >= NOW() - INTERVAL '30 days';


-- Questão 9: tempo de cadastro de cada cliente e data de renovação (1 ano depois).
SELECT nome,
       AGE(NOW(), data_cadastro)                 AS tempo_cadastro,
       (data_cadastro + INTERVAL '1 year')::DATE AS renovacao
FROM clientes;


-- Questão 10: relatório das vendas concluídas com cliente, data e total em formato brasileiro.
SELECT LPAD(v.id_venda::TEXT, 6, '0')                     AS codigo_venda,
       TO_CHAR(v.data_venda, 'DD/MM/YYYY')                AS data_venda,
       c.nome                                             AS cliente,
       TRANSLATE(TO_CHAR(SUM(iv.quantidade * iv.preco_unitario),
                         'FM999,990.00'), ',.', '.,')     AS total_reais
FROM vendas v
INNER JOIN clientes c     ON c.id_cliente = v.id_cliente
INNER JOIN itens_venda iv ON iv.id_venda  = v.id_venda
WHERE v.status = 'CONCLUIDA'
GROUP BY v.id_venda, v.data_venda, c.nome
ORDER BY v.id_venda;
