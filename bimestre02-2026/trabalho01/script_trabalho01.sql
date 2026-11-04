/*
 TRABALHO PRÁTICO 01 - Gestão de Banco de Dados (PostgreSQL) - 2º Bimestre/2026
 TEMA: Livraria
 Aluno: <SEU NOME E SOBRENOME>        RA: ra00XXXX


 JUSTIFICATIVA DA ESCOLHA DO TEMA
 ---------------------------------
 Escolhi o tema "livraria" porque é um negócio com regras claras e fáceis de
 modelar, mas que exige decisões de modelagem interessantes: um livro pode ter
 vários autores e um autor pode ter vários livros (relacionamento N:N), cada
 venda possui vários itens, o estoque precisa ser controlado e o preço
 praticado na venda deve ficar registrado mesmo que o preço do livro mude
 depois. Além disso, é um domínio que se estende bem para as atividades
 práticas seguintes do semestre (views, funções, triggers, índices etc.).

 CONTEXTUALIZAÇÃO DO NEGÓCIO
 ---------------------------
 A "Livraria Páginas & Prosa" é uma livraria física de médio porte que vende
 livros de diversas categorias (literatura, tecnologia, fantasia, etc.).
 Os livros são fornecidos por editoras, escritos por um ou mais autores e
 vendidos a clientes cadastrados por funcionários da loja. O banco de dados
 deve permitir controlar o catálogo, o estoque, o cadastro de clientes e
 funcionários e o registro das vendas, possibilitando análises gerenciais
 (faturamento, livros mais vendidos, desempenho de vendedores etc.).

 OBSERVAÇÃO: todos os dados abaixo (CNPJ, CPF, ISBN, e-mails, telefones e
 valores) são fictícios e usados apenas para fins acadêmicos.

 ORDEM DO SCRIPT
   1) Criação das tabelas e restrições
   2) Inserção da massa de dados
   3) Consultas (SELECT)
*/

-- Recria o esquema do zero para permitir executar o script várias vezes
DROP TABLE IF EXISTS itens_venda   CASCADE;
DROP TABLE IF EXISTS vendas        CASCADE;
DROP TABLE IF EXISTS livro_autor   CASCADE;
DROP TABLE IF EXISTS livros        CASCADE;
DROP TABLE IF EXISTS funcionarios  CASCADE;
DROP TABLE IF EXISTS clientes      CASCADE;
DROP TABLE IF EXISTS categorias    CASCADE;
DROP TABLE IF EXISTS autores       CASCADE;
DROP TABLE IF EXISTS editoras      CASCADE;


/*
   1) CRIAÇÃO DAS TABELAS
*/

-- ----------------------------------------------------------------------------
-- Tabela: editoras
-- Objetivo: cadastrar as editoras que publicam e fornecem os livros vendidos
-- pela livraria. Serve para saber de quem comprar/repor cada título e para
-- analisar o catálogo por fornecedor. Cada livro pertence a uma única editora.
-- ----------------------------------------------------------------------------
CREATE TABLE editoras (
    id_editora  SERIAL       PRIMARY KEY,
    nome        VARCHAR(100) NOT NULL UNIQUE,
    cnpj        CHAR(18)     NOT NULL UNIQUE,
    cidade      VARCHAR(60)  NOT NULL,
    uf          CHAR(2)      NOT NULL,
    email       VARCHAR(100),
    ativa       BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT ck_editoras_uf CHECK (uf = UPPER(uf))
);

-- ----------------------------------------------------------------------------
-- Tabela: autores
-- Objetivo: guardar os dados dos escritores. É separada de "livros" porque um
-- autor pode ter vários livros e um livro pode ter vários autores (a ligação
-- é feita pela tabela associativa "livro_autor").
-- ----------------------------------------------------------------------------
CREATE TABLE autores (
    id_autor        SERIAL       PRIMARY KEY,
    nome            VARCHAR(100) NOT NULL,
    nacionalidade   VARCHAR(50)  NOT NULL DEFAULT 'Não informada',
    ano_nascimento  INTEGER,
    CONSTRAINT ck_autores_ano_nasc CHECK (ano_nascimento IS NULL
                                          OR ano_nascimento BETWEEN 1000 AND 2020)
);

-- ----------------------------------------------------------------------------
-- Tabela: categorias
-- Objetivo: classificar os livros por gênero/assunto (ex.: Fantasia,
-- Tecnologia). Facilita a organização das estantes, a busca pelo cliente e os
-- relatórios de venda por categoria.
-- ----------------------------------------------------------------------------
CREATE TABLE categorias (
    id_categoria  SERIAL       PRIMARY KEY,
    nome          VARCHAR(50)  NOT NULL UNIQUE,
    descricao     VARCHAR(200)
);

-- ----------------------------------------------------------------------------
-- Tabela: livros
-- Objetivo: catálogo principal da livraria. Cada linha é um título à venda,
-- com ISBN, preço de capa e quantidade em estoque. Relaciona-se com a editora
-- que o publica e com a categoria em que é classificado.
-- ----------------------------------------------------------------------------
CREATE TABLE livros (
    id_livro         SERIAL        PRIMARY KEY,
    isbn             CHAR(13)      NOT NULL UNIQUE,
    titulo           VARCHAR(150)  NOT NULL,
    id_editora       INTEGER       NOT NULL REFERENCES editoras(id_editora),
    id_categoria     INTEGER       NOT NULL REFERENCES categorias(id_categoria),
    ano_publicacao   INTEGER       NOT NULL,
    numero_paginas   INTEGER       NOT NULL,
    preco            NUMERIC(10,2) NOT NULL,
    estoque          INTEGER       NOT NULL DEFAULT 0,
    CONSTRAINT ck_livros_ano     CHECK (ano_publicacao BETWEEN 1400 AND 2100),
    CONSTRAINT ck_livros_paginas CHECK (numero_paginas > 0),
    CONSTRAINT ck_livros_preco   CHECK (preco > 0),
    CONSTRAINT ck_livros_estoque CHECK (estoque >= 0)
);

-- ----------------------------------------------------------------------------
-- Tabela: livro_autor
-- Objetivo: tabela associativa que resolve o relacionamento N:N entre livros e
-- autores. Permite registrar obras com mais de um autor. A chave primária é
-- composta, evitando que o mesmo autor seja ligado duas vezes ao mesmo livro.
-- ----------------------------------------------------------------------------
CREATE TABLE livro_autor (
    id_livro  INTEGER NOT NULL REFERENCES livros(id_livro)   ON DELETE CASCADE,
    id_autor  INTEGER NOT NULL REFERENCES autores(id_autor)  ON DELETE CASCADE,
    PRIMARY KEY (id_livro, id_autor)
);

-- ----------------------------------------------------------------------------
-- Tabela: clientes
-- Objetivo: cadastro dos clientes que compram na livraria. Guarda dados de
-- contato e a data de cadastro, permitindo identificar quem compra mais e
-- fazer ações de relacionamento. O CPF e o e-mail são únicos.
-- ----------------------------------------------------------------------------
CREATE TABLE clientes (
    id_cliente     SERIAL       PRIMARY KEY,
    nome           VARCHAR(100) NOT NULL,
    cpf            CHAR(14)     NOT NULL UNIQUE,
    email          VARCHAR(100) UNIQUE,
    telefone       VARCHAR(20),
    cidade         VARCHAR(60)  NOT NULL DEFAULT 'Belo Horizonte',
    data_cadastro  DATE         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT ck_clientes_email CHECK (email IS NULL OR email LIKE '%_@_%._%')
);

-- ----------------------------------------------------------------------------
-- Tabela: funcionarios
-- Objetivo: cadastro dos colaboradores da loja. É usada para registrar qual
-- funcionário realizou cada venda e permite avaliar o desempenho por vendedor.
-- ----------------------------------------------------------------------------
CREATE TABLE funcionarios (
    id_funcionario  SERIAL        PRIMARY KEY,
    nome            VARCHAR(100)  NOT NULL,
    cargo           VARCHAR(30)   NOT NULL,
    salario         NUMERIC(10,2) NOT NULL,
    data_admissao   DATE          NOT NULL,
    ativo           BOOLEAN       NOT NULL DEFAULT TRUE,
    CONSTRAINT ck_func_cargo   CHECK (cargo IN ('GERENTE','VENDEDOR','CAIXA','ESTOQUISTA')),
    CONSTRAINT ck_func_salario CHECK (salario > 0)
);

-- ----------------------------------------------------------------------------
-- Tabela: vendas
-- Objetivo: cabeçalho de cada venda (a "nota"): quem comprou, quem vendeu,
-- quando, como foi pago e a situação. Os livros de cada venda ficam na tabela
-- "itens_venda".
-- ----------------------------------------------------------------------------
CREATE TABLE vendas (
    id_venda         SERIAL      PRIMARY KEY,
    id_cliente       INTEGER     NOT NULL REFERENCES clientes(id_cliente),
    id_funcionario   INTEGER     NOT NULL REFERENCES funcionarios(id_funcionario),
    data_venda       TIMESTAMP   NOT NULL DEFAULT NOW(),
    forma_pagamento  VARCHAR(20) NOT NULL,
    status           VARCHAR(15) NOT NULL DEFAULT 'CONCLUIDA',
    CONSTRAINT ck_vendas_pagamento CHECK (forma_pagamento IN
               ('DINHEIRO','PIX','CARTAO_DEBITO','CARTAO_CREDITO')),
    CONSTRAINT ck_vendas_status    CHECK (status IN ('PENDENTE','CONCLUIDA','CANCELADA'))
);

-- ----------------------------------------------------------------------------
-- Tabela: itens_venda
-- Objetivo: detalhar os livros de cada venda, com a quantidade e o preço
-- unitário praticado no momento (histórico). Resolve o relacionamento N:N
-- entre vendas e livros. Um mesmo livro não se repete na mesma venda.
-- ----------------------------------------------------------------------------
CREATE TABLE itens_venda (
    id_item         SERIAL        PRIMARY KEY,
    id_venda        INTEGER       NOT NULL REFERENCES vendas(id_venda) ON DELETE CASCADE,
    id_livro        INTEGER       NOT NULL REFERENCES livros(id_livro),
    quantidade      INTEGER       NOT NULL DEFAULT 1,
    preco_unitario  NUMERIC(10,2) NOT NULL,
    CONSTRAINT uq_item_venda_livro UNIQUE (id_venda, id_livro),
    CONSTRAINT ck_item_quantidade  CHECK (quantidade > 0),
    CONSTRAINT ck_item_preco       CHECK (preco_unitario > 0)
);


/*
   2) INSERÇÃO DA MASSA DE DADOS
*/

INSERT INTO editoras (nome, cnpj, cidade, uf, email) VALUES
('Globo Livros',          '11.111.111/0001-11', 'Rio de Janeiro', 'RJ', 'contato@globolivros.example.com'),
('Editora Record',        '22.222.222/0001-22', 'Rio de Janeiro', 'RJ', 'contato@record.example.com'),
('Editora Rocco',         '33.333.333/0001-33', 'Rio de Janeiro', 'RJ', 'contato@rocco.example.com'),
('Companhia das Letras',  '44.444.444/0001-44', 'São Paulo',      'SP', 'contato@companhia.example.com'),
('Martins Fontes',        '55.555.555/0001-55', 'São Paulo',      'SP', 'contato@martinsfontes.example.com'),
('Alta Books',            '66.666.666/0001-66', 'Rio de Janeiro', 'RJ', 'contato@altabooks.example.com'),
('Intrínseca',            '77.777.777/0001-77', 'Rio de Janeiro', 'RJ', 'contato@intrinseca.example.com'),
('Pearson Education',     '88.888.888/0001-88', 'São Paulo',      'SP', 'contato@pearson.example.com');

INSERT INTO autores (nome, nacionalidade, ano_nascimento) VALUES
('Machado de Assis',          'Brasileira',  1839),
('João Guimarães Rosa',       'Brasileira',  1908),
('Clarice Lispector',         'Brasileira',  1920),
('Jorge Amado',               'Brasileira',  1912),
('George Orwell',             'Britânica',   1903),
('J. R. R. Tolkien',          'Britânica',   1892),
('Robert C. Martin',          'Americana',   1952),
('Yuval Noah Harari',         'Israelense',  1976),
('Antoine de Saint-Exupéry',  'Francesa',    1900),
('Ramez Elmasri',             'Americana',   NULL),
('Shamkant B. Navathe',       'Americana',   NULL);

INSERT INTO categorias (nome, descricao) VALUES
('Literatura Brasileira', 'Romances, contos e clássicos de autores brasileiros'),
('Ficção Científica',     'Obras de ficção especulativa e distopias'),
('Fantasia',              'Mundos imaginários, magia e aventura'),
('Tecnologia',            'Programação, bancos de dados e computação em geral'),
('História',              'História geral e divulgação histórica e científica'),
('Infantojuvenil',        'Livros voltados ao público infantil e jovem'),
('Romance',               'Romances contemporâneos e de época'),
('Autoajuda',             'Desenvolvimento pessoal e produtividade');

INSERT INTO livros (isbn, titulo, id_editora, id_categoria, ano_publicacao, numero_paginas, preco, estoque) VALUES
('9780000000011', 'Dom Casmurro',                          1, 1, 1899, 256,  39.90, 25),
('9780000000028', 'Grande Sertão: Veredas',                2, 1, 1956, 624,  69.90, 12),
('9780000000035', 'A Hora da Estrela',                     3, 1, 1977, 88,   34.90, 30),
('9780000000042', 'Capitães da Areia',                     4, 1, 1937, 280,  49.90,  8),
('9780000000059', '1984',                                  4, 2, 1949, 416,  44.90, 40),
('9780000000066', 'O Hobbit',                              5, 3, 1937, 336,  59.90, 18),
('9780000000073', 'Código Limpo',                          6, 4, 2009, 425,  89.90,  6),
('9780000000080', 'Sapiens: Uma Breve História da Humanidade', 7, 5, 2011, 464, 79.90, 22),
('9780000000097', 'O Pequeno Príncipe',                    7, 6, 1943, 96,   29.90, 50),
('9780000000103', 'Sistemas de Banco de Dados',            8, 4, 2018, 1152, 129.90, 4);

-- Relacionamento livro x autor (o livro 10 possui dois autores)
INSERT INTO livro_autor (id_livro, id_autor) VALUES
(1, 1), (2, 2), (3, 3), (4, 4), (5, 5),
(6, 6), (7, 7), (8, 8), (9, 9), (10, 10), (10, 11);

INSERT INTO clientes (nome, cpf, email, telefone, cidade, data_cadastro) VALUES
('Ana Beatriz Souza',    '111.111.111-11', 'ana.souza@example.com',      '(31) 99111-1111', 'Belo Horizonte', '2026-01-10'),
('Bruno Carvalho Lima',  '222.222.222-22', 'bruno.lima@example.com',     '(31) 99222-2222', 'Contagem',       '2026-02-14'),
('Carla Mendes Rocha',   '333.333.333-33', 'carla.rocha@example.com',    '(31) 99333-3333', 'Betim',          '2026-03-05'),
('Diego Ferreira Alves', '444.444.444-44', 'diego.alves@example.com',    '(31) 99444-4444', 'Belo Horizonte', '2026-03-20'),
('Eduarda Martins',      '555.555.555-55', 'eduarda.martins@example.com','(31) 99555-5555', 'Nova Lima',      '2026-04-18'),
('Fábio Nogueira',       '666.666.666-66', 'fabio.nogueira@example.com', '(31) 99666-6666', 'Belo Horizonte', '2026-05-22'),
('Giovana Pires',        '777.777.777-77', 'giovana.pires@example.com',  '(31) 99777-7777', 'Sabará',         '2026-06-30'),
('Henrique Duarte',      '888.888.888-88', 'henrique.duarte@example.com','(31) 99888-8888', 'Contagem',       '2026-08-12');

INSERT INTO funcionarios (nome, cargo, salario, data_admissao, ativo) VALUES
('Marcos Vinícius Tavares', 'GERENTE',    6500.00, '2020-03-02', TRUE),
('Patrícia Gomes',          'VENDEDOR',   2800.00, '2022-07-15', TRUE),
('Rafael Cardoso',          'VENDEDOR',   2800.00, '2023-01-09', TRUE),
('Juliana Prado',           'VENDEDOR',   2900.00, '2023-09-04', TRUE),
('Thiago Barbosa',          'CAIXA',      2200.00, '2024-02-19', TRUE),
('Larissa Monteiro',        'ESTOQUISTA', 2300.00, '2024-06-03', TRUE);

INSERT INTO vendas (id_cliente, id_funcionario, data_venda, forma_pagamento, status) VALUES
(1, 2, '2026-09-02 10:15', 'PIX',            'CONCLUIDA'),
(2, 2, '2026-09-05 14:30', 'CARTAO_CREDITO', 'CONCLUIDA'),
(3, 3, '2026-09-10 16:45', 'DINHEIRO',       'CONCLUIDA'),
(4, 2, '2026-09-15 11:20', 'CARTAO_DEBITO',  'CONCLUIDA'),
(1, 3, '2026-09-22 09:50', 'PIX',            'CONCLUIDA'),
(5, 4, '2026-10-01 15:10', 'CARTAO_CREDITO', 'CONCLUIDA'),
(6, 2, '2026-10-07 17:05', 'PIX',            'CANCELADA'),
(7, 3, '2026-10-12 13:40', 'CARTAO_CREDITO', 'CONCLUIDA'),
(2, 4, '2026-10-20 10:00', 'DINHEIRO',       'CONCLUIDA'),
(8, 2, '2026-10-28 18:25', 'PIX',            'PENDENTE');

INSERT INTO itens_venda (id_venda, id_livro, quantidade, preco_unitario) VALUES
(1, 1, 1, 39.90),  (1, 3, 2, 34.90),
(2, 6, 1, 59.90),  (2, 5, 1, 44.90),
(3, 9, 2, 29.90),  (3, 4, 1, 49.90),
(4, 7, 1, 89.90),  (4, 10, 1, 129.90),
(5, 2, 1, 69.90),  (5, 8, 1, 79.90),
(6, 5, 2, 44.90),  (6, 6, 1, 59.90),
(7, 8, 1, 79.90),  (7, 3, 1, 34.90),
(8, 1, 1, 39.90),  (8, 9, 1, 29.90),
(9, 7, 2, 89.90),  (9, 10, 1, 129.90),
(10, 3, 1, 34.90), (10, 4, 2, 49.90);


/*
   3) CONSULTAS (SELECT)
*/

-- Q1) Catálogo completo: livro, editora e categoria (JOIN entre 3 tabelas)
SELECT l.titulo,
       e.nome AS editora,
       c.nome AS categoria,
       l.preco,
       l.estoque
FROM livros l
JOIN editoras   e ON e.id_editora   = l.id_editora
JOIN categorias c ON c.id_categoria = l.id_categoria
ORDER BY c.nome, l.titulo;

-- Q2) Livros com seus autores (relacionamento N:N + agrupamento)
SELECT l.titulo,
       STRING_AGG(a.nome, ', ' ORDER BY a.nome) AS autores
FROM livros l
JOIN livro_autor la ON la.id_livro = l.id_livro
JOIN autores     a  ON a.id_autor  = la.id_autor
GROUP BY l.id_livro, l.titulo
ORDER BY l.titulo;

-- Q3) Livros com estoque baixo (até 10 unidades) - filtro condicional
SELECT titulo, estoque, preco
FROM livros
WHERE estoque <= 10
ORDER BY estoque;

-- Q4) Livros de tecnologia ou fantasia com preço acima de R$ 50 - filtros combinados
SELECT l.titulo, c.nome AS categoria, l.preco
FROM livros l
JOIN categorias c ON c.id_categoria = l.id_categoria
WHERE c.nome IN ('Tecnologia', 'Fantasia')
  AND l.preco > 50
ORDER BY l.preco DESC;

-- Q5) Quantidade de livros e preço médio por editora (GROUP BY + HAVING)
SELECT e.nome AS editora,
       COUNT(l.id_livro)       AS qtd_titulos,
       ROUND(AVG(l.preco), 2)  AS preco_medio
FROM editoras e
JOIN livros l ON l.id_editora = e.id_editora
GROUP BY e.nome
HAVING COUNT(l.id_livro) >= 2
ORDER BY qtd_titulos DESC, e.nome;

-- Q6) Detalhe das vendas concluídas (nota) com cliente, vendedor e valor do item
SELECT v.id_venda,
       TO_CHAR(v.data_venda, 'DD/MM/YYYY HH24:MI') AS data_venda,
       cl.nome AS cliente,
       f.nome  AS vendedor,
       l.titulo,
       iv.quantidade,
       iv.preco_unitario,
       iv.quantidade * iv.preco_unitario AS subtotal
FROM vendas v
JOIN clientes    cl ON cl.id_cliente     = v.id_cliente
JOIN funcionarios f ON f.id_funcionario  = v.id_funcionario
JOIN itens_venda iv ON iv.id_venda       = v.id_venda
JOIN livros       l ON l.id_livro        = iv.id_livro
WHERE v.status = 'CONCLUIDA'
ORDER BY v.id_venda, l.titulo;

-- Q7) Faturamento por categoria (somente vendas concluídas)
SELECT c.nome AS categoria,
       SUM(iv.quantidade)                    AS unidades_vendidas,
       SUM(iv.quantidade * iv.preco_unitario) AS faturamento
FROM itens_venda iv
JOIN vendas     v ON v.id_venda     = iv.id_venda
JOIN livros     l ON l.id_livro     = iv.id_livro
JOIN categorias c ON c.id_categoria = l.id_categoria
WHERE v.status = 'CONCLUIDA'
GROUP BY c.nome
ORDER BY faturamento DESC;

-- Q8) Ranking de livros mais vendidos (top 5)
SELECT l.titulo,
       SUM(iv.quantidade) AS unidades_vendidas
FROM itens_venda iv
JOIN vendas v ON v.id_venda = iv.id_venda
JOIN livros l ON l.id_livro = iv.id_livro
WHERE v.status = 'CONCLUIDA'
GROUP BY l.titulo
ORDER BY unidades_vendidas DESC, l.titulo
LIMIT 5;

-- Q9) Desempenho dos vendedores: nº de vendas e total vendido (GROUP BY + HAVING)
SELECT f.nome AS vendedor,
       COUNT(DISTINCT v.id_venda)             AS qtd_vendas,
       SUM(iv.quantidade * iv.preco_unitario) AS total_vendido
FROM funcionarios f
JOIN vendas      v  ON v.id_funcionario = f.id_funcionario
JOIN itens_venda iv ON iv.id_venda      = v.id_venda
WHERE v.status = 'CONCLUIDA'
GROUP BY f.nome
HAVING SUM(iv.quantidade * iv.preco_unitario) > 100
ORDER BY total_vendido DESC;

-- Q10) Clientes que mais gastaram (ticket total e ticket médio)
SELECT cl.nome AS cliente,
       COUNT(DISTINCT v.id_venda) AS compras,
       SUM(iv.quantidade * iv.preco_unitario) AS total_gasto,
       ROUND(SUM(iv.quantidade * iv.preco_unitario) / COUNT(DISTINCT v.id_venda), 2) AS ticket_medio
FROM clientes cl
JOIN vendas      v  ON v.id_cliente = cl.id_cliente
JOIN itens_venda iv ON iv.id_venda  = v.id_venda
WHERE v.status = 'CONCLUIDA'
GROUP BY cl.nome
ORDER BY total_gasto DESC;

-- Q11) Faturamento por forma de pagamento
SELECT v.forma_pagamento,
       COUNT(DISTINCT v.id_venda)             AS qtd_vendas,
       SUM(iv.quantidade * iv.preco_unitario) AS faturamento
FROM vendas v
JOIN itens_venda iv ON iv.id_venda = v.id_venda
WHERE v.status = 'CONCLUIDA'
GROUP BY v.forma_pagamento
ORDER BY faturamento DESC;

-- Q12) Faturamento mensal
SELECT TO_CHAR(v.data_venda, 'YYYY-MM')       AS mes,
       SUM(iv.quantidade * iv.preco_unitario) AS faturamento
FROM vendas v
JOIN itens_venda iv ON iv.id_venda = v.id_venda
WHERE v.status = 'CONCLUIDA'
GROUP BY TO_CHAR(v.data_venda, 'YYYY-MM')
ORDER BY mes;

-- Q13) Categorias sem nenhuma venda concluída (LEFT JOIN + filtro IS NULL)
SELECT c.nome AS categoria
FROM categorias c
LEFT JOIN livros l       ON l.id_categoria = c.id_categoria
LEFT JOIN itens_venda iv ON iv.id_livro    = l.id_livro
LEFT JOIN vendas v       ON v.id_venda     = iv.id_venda AND v.status = 'CONCLUIDA'
GROUP BY c.nome
HAVING COUNT(v.id_venda) = 0
ORDER BY c.nome;

-- Q14) Vendas não concluídas (canceladas ou pendentes) com o cliente
SELECT v.id_venda, cl.nome AS cliente, v.status, v.forma_pagamento
FROM vendas v
JOIN clientes cl ON cl.id_cliente = v.id_cliente
WHERE v.status <> 'CONCLUIDA'
ORDER BY v.id_venda;
