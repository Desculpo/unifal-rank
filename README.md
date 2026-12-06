# UNIFAL Rank 4.0 — candidato a piloto privado

## Testar e publicar
- `site/index.html`: HTML responsivo; abrir via navegador ou servir com `python -m http.server 8000 --directory site`.
- O catálogo preliminar tem 99 nomes da página oficial https://www.unifal-mg.edu.br/ict/corpo-docente-ict/ (consulta 05/12/2026). Não implica confirmação de exercício nem disciplina. O ranking de demonstração usa apenas nomes fictícios. Não há notas fictícias associadas a docentes reais.
- Crie um projeto Supabase novo, execute `database/schema.sql`, depois `database/catalogo.sql`. Os registros ficam desativados por padrão. Valide cada docente, depois altere `active` para true pelo painel. Não execute em um banco existente sem migração.
- Configure Auth com confirmação de e-mail, apenas provedor e-mail, SMTP próprio, limites, CAPTCHA (exige integração no formulário antes de ativar) e hook Before User Created apontando para `public.restrict_student_signup`. Use a URL HTTPS e redirects autorizados. Não peça senha institucional.
- Em `site/index.html`, preencha `window.RANK_CONFIG` com Project URL e chave publicável/anon, nunca service_role. Configure o projeto de hospedagem estática apontando para a pasta `site` (Vercel, por exemplo). Não coloque o SQL na pasta pública.
- A publicação de estatísticas é manual pelo SQL Editor: `select public.publish_rank();` após checagem de qualidade e moderação. Não use lotes que permitam deduzir votos individuais; revise antes de publicar e retire estatísticas quando necessário. As médias podem ficar desatualizadas até a próxima publicação; remoção de conta/voto exige revisão e atualização dos agregados. Para retirar uma estatística imediatamente, administrador exclui a linha correspondente em published_stats.
- Faça testes com duas contas institucionais e uma externa; verifique login, isolamento RLS, duplicidade, exclusão, 9/10 votos, retirada e atualização dos agregados. O SQL não foi executado em Supabase real nesta entrega. Não publique para a comunidade antes de validar segurança e governança.

## Escopo
Um voto por estudante e docente, atualizado pelo próprio estudante. Disciplina, semestre e curso são contexto privado autodeclarado; não há validação de matrícula, filtro agregado por disciplina nem associação oficial docente-disciplina. Dificuldade e recomendação não alteram a nota geral. Publicação exige dez votos de contas verificadas. Contadores representam apenas avaliações publicadas. Comentários livres desativados. O site de demonstração não coleta credenciais. O login por magic link só funciona após configuração.

## Governança
Defina responsável, contato, aviso de privacidade completo, prazo de retenção, base legal, revisão jurídica e procedimento de contestação/correção/exclusão antes do piloto com terceiros. Não use brasão institucional. Proíba ataques pessoais, exposição de dados privados e campanhas de manipulação. Alunos são pseudônimos perante o público, não anônimos perante administrador. O domínio institucional não garante matrícula ativa. A publicação em lotes reduz, mas não elimina, inferência de votos. Não há painel de moderação ou fluxo de direito de resposta implementado; faça revisão administrativa manual e disponibilize canal antes de abrir votos. Nenhum serviço externo foi criado ou contratado.

Referências: https://supabase.com/docs/guides/auth/auth-hooks/before-user-created-hook ; https://supabase.com/docs/guides/auth/auth-smtp ; https://vercel.com/docs/deployments
