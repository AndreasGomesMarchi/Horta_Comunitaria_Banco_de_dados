CREATE DATABASE IF NOT EXISTS horta_comunitaria;
USE horta_comunitaria;

CREATE TABLE grupos_usuarios (
    id_grupo INT PRIMARY KEY AUTO_INCREMENT,
    nome_grupo VARCHAR(50) NOT NULL UNIQUE,
    descricao TEXT
);

INSERT INTO grupos_usuarios (nome_grupo, descricao) VALUES
('Visitante', 'Acesso básico, apenas visualização de eventos.'),
('Voluntario', 'Pode se inscrever em eventos e registrar atividades.'),
('Coordenador', 'Gerencia parcelas, eventos e outros usuários.');

CREATE TABLE usuarios (
    id_usuario CHAR(36) PRIMARY KEY DEFAULT (UUID()),
    id_grupo INT NOT NULL,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    telefone VARCHAR(20),
    FOREIGN KEY (id_grupo) REFERENCES grupos_usuarios(id_grupo)
);

CREATE TABLE Visitante (
    id_usuario CHAR(36) PRIMARY KEY,
    data_visita DATE NOT NULL,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
);

CREATE TABLE Voluntario (
    id_usuario CHAR(36) PRIMARY KEY,
    disponibilidade VARCHAR(100),
    tempo_colaboracao INT,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
);

CREATE TABLE Coordenador (
    id_usuario CHAR(36) PRIMARY KEY,
    funcao VARCHAR(100),
    area_responsavel VARCHAR(100),
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
);

CREATE TABLE Evento (
    id_evento INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    data_evento DATE NOT NULL,
    descricao TEXT,
    local_evento VARCHAR(100)
);

CREATE TABLE ParticipacaoEvento (
    id_usuario CHAR(36) NOT NULL,
    id_evento INT NOT NULL,
    papel ENUM('Participante', 'Organizador', 'Palestrante') NOT NULL,
    PRIMARY KEY (id_usuario, id_evento),
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_evento) REFERENCES Evento(id_evento) ON DELETE CASCADE
);

CREATE TABLE Parcela (
    id_parcela INT PRIMARY KEY AUTO_INCREMENT,
    tamanho DECIMAL(5, 2) NOT NULL,
    localizacao VARCHAR(100) NOT NULL,
    status ENUM('Livre', 'Cultivando', 'Em Repouso') NOT NULL DEFAULT 'Livre'
);

INSERT INTO Parcela (tamanho, localizacao, status) VALUES
(1.50, 'Setor Norte - Lote 1', 'Cultivando'),
(2.00, 'Setor Norte - Lote 2', 'Cultivando'),
(1.20, 'Setor Leste - Lote 3', 'Em Repouso'),
(3.00, 'Setor Sul - Lote 4', 'Cultivando'),
(2.50, 'Setor Oeste - Lote 5', 'Livre');

CREATE TABLE Produto (
    id_produto INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    tipo ENUM('Verdura', 'Legume', 'Fruta', 'Hortaliça') NOT NULL,
    epoca_plantio VARCHAR(50)
);

CREATE TABLE Cultivo (
    id_produto INT NOT NULL,
    id_parcela INT NOT NULL,
    data_plantio DATE NOT NULL,
    status_cultivo ENUM('Plantado', 'Crescendo', 'ProntoParaColheita', 'Colhido') NOT NULL,
    PRIMARY KEY (id_produto, id_parcela, data_plantio),
    FOREIGN KEY (id_produto) REFERENCES Produto(id_produto),
    FOREIGN KEY (id_parcela) REFERENCES Parcela(id_parcela)
);

CREATE TABLE Colheita (
    id_colheita INT PRIMARY KEY AUTO_INCREMENT,
    id_parcela INT NOT NULL,
    id_produto INT NOT NULL,
    data_colheita DATE NOT NULL,
    quantidade_kg DECIMAL(6, 2) NOT NULL,
    FOREIGN KEY (id_parcela) REFERENCES Parcela(id_parcela),
    FOREIGN KEY (id_produto) REFERENCES Produto(id_produto)
);


-- VIEWS --
CREATE OR REPLACE VIEW vw_DetalhesParticipacaoEvento AS
SELECT
    u.nome AS nome_usuario,
    u.email,
    e.nome AS nome_evento,
    e.data_evento,
    e.local_evento,
    p.papel AS papel_no_evento
FROM
    ParticipacaoEvento p
JOIN
    usuarios u ON p.id_usuario = u.id_usuario
JOIN
    Evento e ON p.id_evento = e.id_evento
ORDER BY
    e.data_evento DESC, u.nome ASC;

CREATE OR REPLACE VIEW vw_ResumoColheitasPorParcela AS
SELECT
    pa.localizacao AS localizacao_parcela,
    pr.nome AS nome_produto,
    co.data_colheita,
    co.quantidade_kg,
    cu.data_plantio
FROM
    Colheita co
JOIN
    Parcela pa ON co.id_parcela = pa.id_parcela
JOIN
    Cultivo cu ON pa.id_parcela = cu.id_parcela AND co.id_produto = cu.id_produto
JOIN
    Produto pr ON co.id_produto = pr.id_produto
ORDER BY
    pa.localizacao, co.data_colheita DESC;


-- INDEX --
CREATE INDEX idx_participacao_id_usuario ON ParticipacaoEvento(id_usuario);
CREATE INDEX idx_participacao_id_evento ON ParticipacaoEvento(id_evento);
CREATE INDEX idx_visitante_id_usuario ON Visitante(id_usuario);
CREATE INDEX idx_voluntario_id_usuario ON Voluntario(id_usuario);
CREATE INDEX idx_coordenador_id_usuario ON Coordenador(id_usuario);
CREATE INDEX idx_colheita_id_parcela ON Colheita(id_parcela);
CREATE INDEX idx_colheita_id_produto ON Colheita(id_produto);
CREATE INDEX idx_cultivo_id_produto ON Cultivo(id_produto);
CREATE INDEX idx_cultivo_id_parcela ON Cultivo(id_parcela);
CREATE UNIQUE INDEX idx_usuario_email_unique ON usuarios(email);
CREATE INDEX idx_evento_data ON Evento(data_evento);
CREATE INDEX idx_colheita_data ON Colheita(data_colheita);


-- USERS E PERMISSÕES --
CREATE USER if not exists'usuario_relatorios'@'localhost' IDENTIFIED BY 'senha_leitura_123';
GRANT SELECT ON horta_comunitaria.* TO 'usuario_relatorios'@'localhost';

CREATE USER if not exists'app_user'@'localhost' IDENTIFIED BY 'senha_app_456';
GRANT SELECT ON horta_comunitaria.* TO 'app_user'@'localhost';
GRANT INSERT, UPDATE, DELETE ON horta_comunitaria.Visitante TO 'app_user'@'localhost';
GRANT INSERT, UPDATE, DELETE ON horta_comunitaria.Voluntario TO 'app_user'@'localhost';
GRANT INSERT, UPDATE, DELETE ON horta_comunitaria.ParticipacaoEvento TO 'app_user'@'localhost';
GRANT INSERT, UPDATE, DELETE ON horta_comunitaria.Colheita TO 'app_user'@'localhost';
GRANT INSERT, UPDATE ON horta_comunitaria.Cultivo TO 'app_user'@'localhost';

CREATE USER if not exists 'admin_horta'@'localhost' IDENTIFIED BY 'senha_admin_789';
GRANT ALL PRIVILEGES ON horta_comunitaria.* TO 'admin_horta'@'localhost';
GRANT CREATE USER ON *.* TO 'admin_horta'@'localhost' WITH GRANT OPTION;

FLUSH PRIVILEGES;


-- PROCEDURES/FUNÇÕES--
DELIMITER $$

CREATE FUNCTION TotalColhidoPorProduto(
    p_id_produto INT
)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN

    DECLARE v_total_kg DECIMAL(10, 2);

    SELECT SUM(quantidade_kg)
    INTO v_total_kg
    FROM Colheita
    WHERE id_produto = p_id_produto;

    RETURN IFNULL(v_total_kg, 0.00);

END$$

DELIMITER ;

INSERT INTO Produto (nome, tipo, epoca_plantio) VALUES
('Alface', 'Verdura', 'Outono e Primavera'),
('Tomate', 'Legume', 'Primavera'),
('Cenoura', 'Legume', 'Inverno e Outono'),
('Morango', 'Fruta', 'Primavera'),
('Banana', 'Fruta', 'Ano todo'),
('Couve', 'Verdura', 'Outono e Inverno'),
('Abobrinha', 'Legume', 'Primavera e Verão'),
('Laranja', 'Fruta', 'Inverno'),
('Manjericão', 'Hortaliça', 'Primavera e Verão'),
('Salsinha', 'Hortaliça', 'Outono e Inverno');

INSERT INTO Colheita (id_parcela, id_produto, data_colheita, quantidade_kg) VALUES
(1, 1, '2025-04-15', 120.50),  -- Alface
(2, 2, '2025-02-10', 350.00),  -- Tomate
(3, 3, '2025-06-20', 200.75),  -- Cenoura
(1, 4, '2025-09-05', 180.00),  -- Morango
(4, 5, '2025-08-12', 450.30),  -- Banana
(2, 6, '2025-07-18', 250.00),  -- Couve
(3, 7, '2025-12-02', 310.25),  -- Abobrinha
(5, 8, '2025-06-25', 520.00),  -- Laranja
(4, 9, '2025-11-10', 45.75),   -- Manjericão
(5, 10, '2025-05-22', 60.50);  -- Salsinha

select nome, epoca_plantio, TotalColhidoPorProduto(id_produto) AS total_colhido_kg FROM Produto WHERE tipo = 'Legume';

DELIMITER $$

CREATE PROCEDURE RegistrarVoluntario(
    IN p_nome VARCHAR(100),
    IN p_email VARCHAR(100),
    IN p_telefone VARCHAR(20),
    IN p_disponibilidade VARCHAR(100)
)
BEGIN
    -- 1. Declara variáveis
    DECLARE v_id_grupo_voluntario INT;
    DECLARE v_uuid_usuario CHAR(36);

    -- 2. Declara um "manipulador de erro" para a transação
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL; 
    END;

    -- 3. Encontra o ID do grupo 'Voluntario'
    SELECT id_grupo INTO v_id_grupo_voluntario
    FROM grupos_usuarios WHERE nome_grupo = 'Voluntario' LIMIT 1;

    -- 4. Gera o UUID manualmente para poder usá-lo em ambas as tabelas
    SET v_uuid_usuario = UUID();

    -- 5. Inicia a Transação
    START TRANSACTION;

        -- 6. Inserir na tabela 'usuarios'
        INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone)
        VALUES (v_uuid_usuario, v_id_grupo_voluntario, p_nome, p_email, p_telefone);

        -- 7. Inserir na tabela 'Voluntario'
        INSERT INTO Voluntario (id_usuario, disponibilidade, tempo_colaboracao)
        VALUES (v_uuid_usuario, p_disponibilidade, 0); -- Começa com 0 horas
    COMMIT;

END$$

DELIMITER ;

CALL RegistrarVoluntario(
    'Ana Silva',
    'ana.silva@email.com',
    '+55 (11) 98765-4321',
    'Finais de semana'
);

select * from voluntario ;
select * from usuarios ;


-- TRIGGERS --
-- Ao adicionar algum produto no cultivo ele atualizara a parcela para 'Cultivando' 
DELIMITER $$
CREATE TRIGGER t_atualiza_status_parcela
AFTER INSERT ON Cultivo
FOR EACH ROW
BEGIN
	UPDATE Parcela
    SET status = 'Cultivando'
    where id_parcela = NEW.id_parcela;
END$$
DELIMITER ;


-- Se a parcela estiver com produtos dentro ela será contada por qtd e quando colhida e os produtos chegarem a 0 ela será considerada livre.
DELIMITER $$
CREATE TRIGGER t_libera_parcela
AFTER UPDATE ON Cultivo
FOR EACH ROW 
BEGIN
	DECLARE qtd INT;
    SELECT COUNT(*) INTO qtd
    FROM Cultivo
    WHERE id_parcela = NEW.id_parcela
    AND status_cultivo <> 'Colhido';
    
    IF qtd = 0 THEN
    UPDATE Parcela
    SET status = 'Livre'
    WHERE id_parcela = NEW.id_parcela;
    END IF;
END$$

DELIMITER ;


-- DADOS --
UPDATE usuarios
SET nome = 'Joui Jouki' --
WHERE email = 'ana.silva@email.com';

INSERT INTO Produto (nome, tipo, epoca_plantio) VALUES
('Rúcula', 'Verdura', 'Outono e Inverno'),
('Beterraba', 'Legume', 'Ano todo'),
('Maçã', 'Fruta', 'Inverno'),
('Hortelã', 'Hortaliça', 'Primavera e Verão'),
('Pimentão', 'Legume', 'Verão');
-- (Total agora: 15 produtos)


SET @coord1_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@coord1_uuid, 3, 'Senhor Veríssimo', 'verissimo@horta.com', '+55 (21) 91111-2222'); --
INSERT INTO Coordenador (id_usuario, funcao, area_responsavel) VALUES
(@coord1_uuid, 'Gerente de Parcelas', 'Setor Norte');

SET @coord2_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@coord2_uuid, 3, 'Agatha Volkomenn', 'agatha.v@horta.com', '+55 (31) 92222-3333'); --
INSERT INTO Coordenador (id_usuario, funcao, area_responsavel) VALUES
(@coord2_uuid, 'Coordenadora de Eventos', 'Eventos');

SET @coord3_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@coord3_uuid, 3, 'Tristan Monteiro', 'tristan.m@horta.com', '+55 (41) 93333-4444'); --
INSERT INTO Coordenador (id_usuario, funcao, area_responsavel) VALUES
(@coord3_uuid, 'Gestor de Voluntários', 'Recursos Humanos');

SET @coord4_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@coord4_uuid, 3, 'Kian', 'kian@horta.com', '+55 (51) 94444-5555'); --
INSERT INTO Coordenador (id_usuario, funcao, area_responsavel) VALUES
(@coord4_uuid, 'Logística de Colheita', 'Distribuição');

SET @coord5_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@coord5_uuid, 3, 'Aaron', 'aaron@horta.com', '+55 (61) 95555-6666'); --
INSERT INTO Coordenador (id_usuario, funcao, area_responsavel) VALUES
(@coord5_uuid, 'Manutenção', 'Setor Leste/Oeste');

CALL RegistrarVoluntario('Arthur Cervero', 'arthur.c@email.com', '+55 (11) 91234-5678', 'Sábados de manhã'); --
CALL RegistrarVoluntario('Beatrice Portinari', 'beatrice.p@email.com', '+55 (21) 92345-6789', 'Quartas à tarde'); --
CALL RegistrarVoluntario('Cesar Oliveira (Kaiser)', 'kaiser@email.com', '+55 (31) 93456-7890', 'Finais de semana'); --
CALL RegistrarVoluntario('Daniel Hartmann', 'daniel.h@email.com', '+55 (41) 94567-8901', 'Segundas e Sextas'); --
CALL RegistrarVoluntario('Elizabeth Webber', 'elizabeth.w@email.com', '+55 (51) 95678-9012', 'Sábados'); --
CALL RegistrarVoluntario('Erin Parker', 'erin.p@email.com', '+55 (61) 96789-0123', 'Domingos'); --
CALL RegistrarVoluntario('Thiago Fritz', 'thiago.f@email.com', '+55 (71) 97890-1234', 'Terças'); --
CALL RegistrarVoluntario('Cristopher Cohen', 'cristopher.c@email.com', '+55 (81) 98901-2345', 'Quinzenalmente'); --
CALL RegistrarVoluntario('Fernando Carvalho', 'fernando.c@email.com', '+55 (91) 99012-3456', 'Sábados à tarde'); --
CALL RegistrarVoluntario('Luciano', 'luciano@email.com', '+55 (11) 90123-4567', 'Feriados'); --
CALL RegistrarVoluntario('Dante', 'dante@email.com', '+55 (21) 91122-3344', 'Sábados'); --
CALL RegistrarVoluntario('Alexsander Kothe', 'alexsander.k@email.com', '+55 (31) 92233-4455', 'Manhãs de Sábado'); --
CALL RegistrarVoluntario('Gabriel Opspor', 'gabriel.o@email.com', '+55 (41) 93344-5566', 'Quartas'); --
CALL RegistrarVoluntario('Samuel Norte', 'samuel.n@email.com', '+55 (51) 94455-6677', 'Sábados'); --
CALL RegistrarVoluntario('Mia', 'mia@email.com', '+55 (61) 95566-7788', 'Flexível'); --

SET @visit1_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit1_uuid, 1, 'Ivete Beicur', 'ivete.b@visitante.com', '+55 (11) 99999-0001'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit1_uuid, '2025-10-01');

SET @visit2_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit2_uuid, 1, 'Brúlio Cervero', 'brulio.c@visitante.com', '+55 (11) 99999-0002'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit2_uuid, '2025-10-03');

SET @visit3_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit3_uuid, 1, 'Henri', 'henri@visitante.com', '+55 (11) 99999-0003'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit3_uuid, '2025-10-05');

SET @visit4_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit4_uuid, 1, 'Anthony Scelto', 'anthony.s@visitante.com', '+55 (11) 99999-0004'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit4_uuid, '2025-10-05');

SET @visit5_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit5_uuid, 1, 'Angelina Florence', 'angelina.f@visitante.com', '+55 (11) 99999-0005'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit5_uuid, '2025-10-10');

SET @visit6_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit6_uuid, 1, 'Amora Aleno', 'amora.a@visitante.com', '+55 (11) 99999-0006'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit6_uuid, '2025-10-12');

SET @visit7_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit7_uuid, 1, 'Barnabé Aleno', 'barnabe.a@visitante.com', '+55 (11) 99999-0007'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit7_uuid, '2025-10-15');

SET @visit8_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit8_uuid, 1, 'Lívia Lima', 'livia.l@visitante.com', '+55 (11) 99999-0008'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit8_uuid, '2025-10-20');

SET @visit9_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit9_uuid, 1, 'Pedro Nemiera', 'pedro.n@visitante.com', '+55 (11) 99999-0009'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit9_uuid, '2025-10-22');

SET @visit10_uuid = UUID();
INSERT INTO usuarios (id_usuario, id_grupo, nome, email, telefone) VALUES
(@visit10_uuid, 1, 'Celestino Vurtoren', 'celestino.v@visitante.com', '+55 (11) 99999-0010'); --
INSERT INTO Visitante (id_usuario, data_visita) VALUES
(@visit10_uuid, '2025-10-25');

INSERT INTO Evento (nome, data_evento, descricao, local_evento) VALUES
('Mutirão de Plantio - Primavera', '2025-09-28', 'Vamos plantar novas mudas de primavera.', 'Setor Norte'),
('Oficina de Compostagem', '2025-10-15', 'Aprenda a fazer sua própria composteira.', 'Área Comum'),
('Dia da Colheita de Outono', '2025-11-05', 'Celebração e colheita dos produtos de outono.', 'Setor Leste'),
('Workshop de Hortas Urbanas', '2025-11-20', 'Técnicas para cultivar em pequenos espaços.', 'Auditório'),
('Festa de Fim de Ano da Horta', '2025-12-15', 'Confraternização da comunidade.', 'Área Comum');
-- (Eventos com IDs 1 a 5)

-- (Usando os @uuid das variáveis e sub-selects para os voluntários)

-- Evento 1 (Mutirão)
INSERT INTO ParticipacaoEvento (id_usuario, id_evento, papel) VALUES
(@coord1_uuid, 1, 'Organizador'), -- Senhor Veríssimo
((SELECT id_usuario FROM usuarios WHERE email = 'ana.silva@email.com'), 1, 'Participante'), -- Joui Jouki
((SELECT id_usuario FROM usuarios WHERE email = 'arthur.c@email.com'), 1, 'Participante'), -- Arthur Cervero
((SELECT id_usuario FROM usuarios WHERE email = 'beatrice.p@email.com'), 1, 'Participante'), -- Beatrice Portinari
(@visit1_uuid, 1, 'Participante'); -- Ivete Beicur

-- Evento 2 (Compostagem)
INSERT INTO ParticipacaoEvento (id_usuario, id_evento, papel) VALUES
(@coord2_uuid, 2, 'Organizador'), -- Agatha Volkomenn
((SELECT id_usuario FROM usuarios WHERE email = 'elizabeth.w@email.com'), 2, 'Palestrante'), -- Elizabeth Webber
((SELECT id_usuario FROM usuarios WHERE email = 'kaiser@email.com'), 2, 'Participante'), -- Kaiser
(@visit2_uuid, 2, 'Participante'), -- Brúlio Cervero
(@visit3_uuid, 2, 'Participante'); -- Henri

-- Evento 3 (Colheita de Outono)
INSERT INTO ParticipacaoEvento (id_usuario, id_evento, papel) VALUES
(@coord4_uuid, 3, 'Organizador'), -- Kian
((SELECT id_usuario FROM usuarios WHERE email = 'ana.silva@email.com'), 3, 'Participante'), -- Joui Jouki
((SELECT id_usuario FROM usuarios WHERE email = 'erin.p@email.com'), 3, 'Participante'), -- Erin Parker
((SELECT id_usuario FROM usuarios WHERE email = 'thiago.f@email.com'), 3, 'Participante'); -- Thiago Fritz

-- Evento 4 (Workshop)
INSERT INTO ParticipacaoEvento (id_usuario, id_evento, papel) VALUES
(@coord2_uuid, 4, 'Organizador'), -- Agatha Volkomenn
(@coord3_uuid, 4, 'Palestrante'), -- Tristan Monteiro
(@visit4_uuid, 4, 'Participante'), -- Anthony Scelto
(@visit5_uuid, 4, 'Participante'); -- Angelina Florence

-- Evento 5 (Festa)
INSERT INTO ParticipacaoEvento (id_usuario, id_evento, papel) VALUES
(@coord1_uuid, 5, 'Organizador'), -- Senhor Veríssimo
(@coord2_uuid, 5, 'Organizador'), -- Agatha Volkomenn
(@coord3_uuid, 5, 'Organizador'), -- Tristan Monteiro
((SELECT id_usuario FROM usuarios WHERE email = 'ana.silva@email.com'), 5, 'Participante'), -- Joui Jouki
((SELECT id_usuario FROM usuarios WHERE email = 'arthur.c@email.com'), 5, 'Participante'), -- Arthur Cervero
(@visit1_uuid, 5, 'Participante'), -- Ivete Beicur
(@visit2_uuid, 5, 'Participante'); -- Brúlio Cervero


INSERT INTO Cultivo (id_produto, id_parcela, data_plantio, status_cultivo) VALUES
(1, 1, '2025-03-01', 'Colhido'),  -- Alface (Colheita original 1)
(2, 2, '2024-11-15', 'Colhido'), -- Tomate (Colheita original 2)
(3, 3, '2025-03-10', 'Colhido'),  -- Cenoura (Colheita original 3)
(4, 1, '2025-07-20', 'Colhido'),  -- Morango (Colheita original 4)
(5, 4, '2024-08-01', 'Colhido'), -- Banana (Colheita original 5)
(6, 2, '2025-05-05', 'Colhido'),  -- Couve (Colheita original 6)
(7, 3, '2025-08-15', 'Colhido'),  -- Abobrinha (Colheita original 7)
(8, 5, '2025-01-20', 'Colhido'),  -- Laranja (Colheita original 8)
(9, 4, '2025-09-01', 'Colhido'),  -- Manjericão (Colheita original 9)
(10, 5, '2025-03-15', 'Colhido'); -- Salsinha (Colheita original 10)


INSERT INTO Cultivo (id_produto, id_parcela, data_plantio, status_cultivo) VALUES
(11, 1, '2025-10-01', 'Crescendo'),          -- Rúcula (ID 11) na Parcela 1
(12, 2, '2025-09-15', 'Plantado'),           -- Beterraba (ID 12) na Parcela 2
(13, 5, '2025-05-01', 'ProntoParaColheita'), -- Maçã (ID 13) na Parcela 5
(14, 4, '2025-09-05', 'Crescendo'),          -- Hortelã (ID 14) na Parcela 4
(15, 3, '2025-10-20', 'Plantado');           -- Pimentão (ID 15) na Parcela 3


-- Colhendo a Maçã (ID 13) que estava 'ProntoParaColheita'
INSERT INTO Colheita (id_parcela, id_produto, data_colheita, quantidade_kg) VALUES
(5, 13, '2025-11-12', 82.40);

UPDATE Cultivo
SET status_cultivo = 'Colhido'
WHERE id_produto = 13 AND id_parcela = 5 AND data_plantio = '2025-05-01';

-- Colhendo um pouco da Rúcula (ID 11)
INSERT INTO Colheita (id_parcela, id_produto, data_colheita, quantidade_kg) VALUES
(1, 11, '2025-11-10', 25.00);


SELECT 'Total de Usuários' AS Tabela, COUNT(*) AS Quantidade FROM usuarios
UNION ALL
SELECT 'Total de Produtos' AS Tabela, COUNT(*) FROM Produto
UNION ALL
SELECT 'Total de Eventos' AS Tabela, COUNT(*) FROM Evento
UNION ALL
SELECT 'Total de Participações' AS Tabela, COUNT(*) FROM ParticipacaoEvento
UNION ALL
SELECT 'Total de Cultivos' AS Tabela, COUNT(*) FROM Cultivo
UNION ALL
SELECT 'Total de Colheitas' AS Tabela, COUNT(*) FROM Colheita;

ALTER TABLE usuarios
ADD COLUMN senha VARCHAR(255) NOT NULL;


insert into usuarios (nome, email, senha, id_grupo)
values ("Andreas_admin", "admin@teste.com", "$2b$12$wEneaSyMYSqWdFRAxy9mFel5DA0XBWuVuTVIWxKyAo/lDzOjDzgLC", 1);

DROP TABLE IF EXISTS hortas;

CREATE TABLE hortas (
    id_horta CHAR(36) PRIMARY KEY DEFAULT (UUID()),
    nome VARCHAR(100) NOT NULL,
    localizacao VARCHAR(255) NOT NULL,
    data_criacao DATE NOT NULL
);


INSERT INTO Hortas (id_horta, nome, localizacao, data_criacao)
VALUES (UUID(), "Horta Central", "Setor Norte", CURDATE());

GRANT SELECT, INSERT, UPDATE, DELETE
ON horta_comunitaria.*
TO 'app_user'@'127.0.0.1';

FLUSH PRIVILEGES;

CREATE USER IF NOT EXISTS 'app_user'@'127.0.0.1' IDENTIFIED BY 'senha_app_456';

INSERT INTO grupos_usuarios (nome_grupo, descricao)
VALUES ("Admin", "Controle total");

select * from grupos_usuarios;

GRANT ALL PRIVILEGES ON horta_comunitaria.* TO 'app_user'@'127.0.0.1';
FLUSH PRIVILEGES;

-- Conecte-se como root ou um usuário com privilégios
GRANT CREATE, ALTER, INSERT, SELECT, UPDATE, DELETE ON meu_banco.* TO 'app_user'@'localhost';
FLUSH PRIVILEGES;

SELECT * FROM grupos_usuarios;



