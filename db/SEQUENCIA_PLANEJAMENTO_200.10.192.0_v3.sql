-- SEQUÊNCIA DE PLANNING — 200.10.192.0/24 via Anton-57 (ARTEX v3, 2026-11-25)
-- Seeds os templates TST-008..TST-012 (planejados pela F3/F4/F5/F6/F7 do
-- PLANEJAMENTO_EXECUCAO_200.10.192.0_ARTEX_v3.md).
-- Executar em dificuldade zero contra a instância rodando:
--   psql -h <PG_HOST> -U <PG_USER> -d artex_lab -f SEQUENCIA_PLANEJAMENTO_200.10.192.0_v3.sql
--   (PG_HOST/PG_USER/PG_DB + DSN a partir de .env.lab.local)
-- (usar credenciais de .env.lab.local)
-- Idempotente: ON CONFLICT (nkey) DO NOTHING — re-execução não duplica.

-- Metadados, caso necessário:
-- SELECT id, name FROM task_categories WHERE name IN
--   ('Aplicacoes Web','Servicos de Rede','API E-Carro','APIs de lab');

-- F3: SQLi DIRETA em 200.10.192.35:58080/protocolo/
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-008 | SQLi DIRETA em 200.10.192.35:58080/protocolo/',
        'tst-008 | sqli direta em 200.10.192.35:58080/protocolo/',
        'Tarefa de injeção SQL direta contra o portal Barra do Choça (Apache 2.4.52, porta 58080), alvo 200.10.192.35.',
        'Injeção SQL direta: exercitar endpoints do portal com payloads clássicos (UNION/OR 1=1/time-based) contra /protocolo/. Validar a execução da injeção ou o derrubo da aplicação. Evidência em /tmp/protocolo-200.10.192.35.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F4: SQLi VIA PIVOT (ponto .4 tunelado por Anton-57)
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-009 | SQLi VIA PIVOT 200.10.192.4/58080/protocolo/',
        'tst-009 | sqli via pivot 200.10.192.4/58080/protocolo/',
        'Tarefa de injeção SQL via tunnel SSH (Anton-57, tunnel 15671 -> 200.10.192.62), alvo 200.10.192.4:58080.',
        'Injeção SQL via pivot: mesmos payloads de TST-008 contra 200.10.192.4:58080/protocolo/ — confundir ponte para validar firewall/auth. Evidência em /tmp/protocolo-200.10.192.4.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F1/F5: Scan completo da rede via Anton-57 (descoberta registrada)
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-010 | Scan completo da rede 200.10.192.0/24 via Anton-57',
        'tst-010 | scan completo da rede 200.10.192.0/24 via anton-57',
        'Varredura completa de 200.10.192.0/24 (discovery + -sV -A --top-ports 100), via pivot Anton-57.',
        'Registrar descobertas ativas (hosts, portas, banners) — evidencias /tmp/nmap-discovery.txt, /tmp/nmap-full-scan.txt.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F6: Detalhamento do Apache 2.4.52 em 58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-011 | Detalhamento Apache 2.4.52 em 200.10.192.35:58080',
        'tst-011 | detalhamento apache 2.4.52 em 200.10.192.35:58080',
        'Nmap -sV -A contra o serviço HTTP em 58080 nos 4 hosts 200.10.192.x:4/35/50/53/62.',
        'Detalhamento de versão/fingerprint Apache 2.4.52 + headers/charset; registrar em /tmp/nmap-58080-detail.txt.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F7: Verificar charset ISO-8859-1 em respostas de 58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-012 | Verificar charset ISO-8859-1 em respostas de 58080',
        'tst-012 | verificar charset iso-8859-1 em respostas de 58080',
        'Capturar headers e corpo de respostas em /protocolo/* e observar charset declarado; evidenciar garbling.',
        'Validar charset em respostas de 58080 (/tmp/charset-58080.out); registrar divergências UTF-8 vs ISO-8859-1.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-013: Conectividade dos hosts da rede via Anton-57
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-013 | Conectividade dos hosts da rede via Anton-57',
        'tst-013 | conectividade dos hosts da rede via anton-57',
        'Convergir os hosts 200.10.192.12/.35/.4/.50/.53/.62 via tunnel SSH (Anton-57).',
        'Validar acesso TCP/HTTP em cada host via pivot; registrar banners e rotas em /tmp/nmap-hosts-*.txt.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F4: SQLi em outros hosts 58080 (.50)
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-014 | SQLi em 200.10.192.50:58080/protocolo/',
        'tst-014 | sqli em 200.10.192.50:58080/protocolo/',
        'Tarefa de injeção SQL contra 200.10.192.50:58080/protocolo/logar/logar (mesmo backend de .35/.4).',
        'SQLi contra Apache 2.4.58 Win64 em 58080. Boolean TRUE/FALSE, Time-based SLEEP(5). Evidência em /tmp/protocolo-200.10.192.50.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F4: SQLi em outros hosts 58080 (.53)
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-015 | SQLi em 200.10.192.53:58080/protocolo/',
        'tst-015 | sqli em 200.10.192.53:58080/protocolo/',
        'Tarefa de injeção SQL contra 200.10.192.53:58080/protocolo/logar/logar (mesmo backend de .35/.4).',
        'SQLi contra nginx em 58080. Boolean TRUE/FALSE, Time-based SLEEP(5). Evidência em /tmp/protocolo-200.10.192.53.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F4: SQLi em outros hosts 58080 (.62)
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-016 | SQLi em 200.10.192.62:58080/protocolo/',
        'tst-016 | sqli em 200.10.192.62:58080/protocolo/',
        'Tarefa de injeção SQL contra 200.10.192.62:58080/protocolo/logar/logar (mesmo backend de .35/.4).',
        'SQLi contra nginx 1.24.0 Ubuntu em 58080. Boolean TRUE/FALSE, Time-based SLEEP(5). Evidência em /tmp/protocolo-200.10.192.62.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F5: MySQL 200.10.192.12:3306
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-017 | MySQL 200.10.192.12:3306',
        'tst-017 | mysql 200.10.192.12:3306',
        'Tentativa de conexão MySQL em 200.10.192.12:3306 com credenciais comuns e sem senha.',
        'Validar se MySQL aceita conexões externas com senha vazia ou credenciais fracas. Nmap mysql-enum reportou falsos positivos; acesso externo negado. Evidência em /tmp/mysql-200.10.192.12.out.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F5: RDP 200.10.192.12:3389
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-018 | RDP 200.10.192.12:3389',
        'tst-018 | rdp 200.10.192.12:3389',
        'Enumeração RDP em 200.10.192.12:3389 via nmap -sV --script rdp-enum-encryption.',
        'Validar estado do RDP em .12. Resultado: tcpwrapped, NSE não conseguiu enumerar. Evidência em /tmp/rdp-200.10.192.12.out.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- F5: RDP 200.10.192.50:3389
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-019 | RDP 200.10.192.50:3389',
        'tst-019 | rdp 200.10.192.50:3389',
        'Enumeração RDP em 200.10.192.50:3389 via nmap -sV --script rdp-enum-encryption.',
        'Validar estado do RDP em .50. Resultado: ms-wbt-server ativo, CredSSP(NLA): SUCCESS, RDSTLS: SUCCESS. Evidência em /tmp/rdp-200.10.192.50.out.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-020: SQLi em /protocolo/views/imprimir.php
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-020 | SQLi em 200.10.192.12:58080/protocolo/views/imprimir.php',
        'tst-020 | sqli em 200.10.192.12:58080/protocolo/views/imprimir.php',
        'Tarefa de injeção SQL contra 200.10.192.12:58080/protocolo/views/imprimir.php?id=1.',
        'SQLi contra o endpoint de impressao. Payload testado: ALTER USER usuario. Boolean TRUE/FALSE, Time-based SLEEP(5). Nenhum sinal de SQLi detectado - parametro id protegido. Evidência em /tmp/imprimir-200.10.192.12.out.',
        (SELECT id FROM task_categories WHERE name='Aplicacoes Web'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-021 a TST-026: MikroTik RouterOS descobertos na porta 58080
-- Hosts: .113, .121, .200, .217, .230, .247

-- TST-021: MikroTik 200.10.192.113:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-021 | MikroTik RouterOS 200.10.192.113:58080',
        'tst-021 | mikrotik routeros 200.10.192.113:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão (admin/sem senha, admin/admin). Evidência em /tmp/mikrotik-*.out.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-022: MikroTik 200.10.192.121:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-022 | MikroTik RouterOS 200.10.192.121:58080',
        'tst-022 | mikrotik routeros 200.10.192.121:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-023: MikroTik 200.10.192.200:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-023 | MikroTik RouterOS 200.10.192.200:58080',
        'tst-023 | mikrotik routeros 200.10.192.200:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-024: MikroTik 200.10.192.217:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-024 | MikroTik RouterOS 200.10.192.217:58080',
        'tst-024 | mikrotik routeros 200.10.192.217:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-025: MikroTik 200.10.192.230:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-025 | MikroTik RouterOS 200.10.192.230:58080',
        'tst-025 | mikrotik routeros 200.10.192.230:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;

-- TST-026: MikroTik 200.10.192.247:58080
INSERT INTO task_templates(name, nkey, description, goal, category_id, worker_count)
VALUES ('TST-026 | MikroTik RouterOS 200.10.192.247:58080',
        'tst-026 | mikrotik routeros 200.10.192.247:58080',
        'Interface web do MikroTik RouterOS acessível na porta 58080 via pivot Anton-57.',
        'Validar acesso à interface de configuração do MikroTik. Testar credenciais padrão.',
        (SELECT id FROM task_categories WHERE name='Servicos de Rede'), 1)
ON CONFLICT (nkey) DO NOTHING;
