DROP TRIGGER IF EXISTS trg_log_livros ON livros;
DROP TABLE IF EXISTS log_livros CASCADE;

CREATE TABLE log_livros (
    id_log         SERIAL      PRIMARY KEY,
    id_livro       INTEGER     NOT NULL,
    operacao       VARCHAR(10) NOT NULL,
    dados_antigos  JSONB,
    dados_novos    JSONB,
    usuario        VARCHAR(50) NOT NULL DEFAULT CURRENT_USER,
    data_log       TIMESTAMP   NOT NULL DEFAULT NOW(),
    CONSTRAINT ck_log_livros_operacao CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- Grava em log_livros o estado antigo e o novo do registro alterado
CREATE OR REPLACE FUNCTION fn_log_livros()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_livros (id_livro, operacao, dados_novos)
        VALUES (NEW.id_livro, TG_OP, TO_JSONB(NEW));
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO log_livros (id_livro, operacao, dados_antigos, dados_novos)
        VALUES (NEW.id_livro, TG_OP, TO_JSONB(OLD), TO_JSONB(NEW));
        RETURN NEW;
    ELSE
        INSERT INTO log_livros (id_livro, operacao, dados_antigos)
        VALUES (OLD.id_livro, TG_OP, TO_JSONB(OLD));
        RETURN OLD;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_livros
AFTER INSERT OR UPDATE OR DELETE ON livros
FOR EACH ROW EXECUTE FUNCTION fn_log_livros();


-- Teste: insere, altera e remove um livro e consulta o log
INSERT INTO livros (isbn, titulo, id_editora, id_categoria, ano_publicacao, numero_paginas, preco, estoque)
VALUES ('9780000000110', 'Livro de Teste', 1, 1, 2026, 100, 50.00, 5);

UPDATE livros SET preco = 55.00, estoque = 3 WHERE isbn = '9780000000110';

DELETE FROM livros WHERE isbn = '9780000000110';

SELECT id_log, id_livro, operacao, usuario, data_log,
       dados_antigos ->> 'preco' AS preco_antigo,
       dados_novos   ->> 'preco' AS preco_novo
FROM log_livros
ORDER BY id_log;
