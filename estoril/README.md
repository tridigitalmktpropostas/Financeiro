# Estoril Gestão

Plataforma de gestão integrada planejada para a Chocolates Estoril.

## Escopo do produto
- Operação: estoque, fornecedores, cotações, compras, fichas técnicas, produção e lotes.
- Gestão: projetos, tarefas, Kanban, responsáveis, prioridades e prazos.
- Planejamento: calendário anual de 12 meses para campanhas, datas comemorativas, ações comerciais, produção e compromissos financeiros.
- Financeiro: receitas, despesas, investimentos, vencimentos, centros de custo, orçamento e visão planejado x realizado.
- Metas: objetivos por área, indicadores, responsáveis e progresso.
- Equipe: painel compartilhado com perfis individuais e atribuição de responsabilidades.

## Ambiente
- Projeto Supabase isolado: `axcagcecwtmmlkzeakrq` (região São Paulo).
- Organização: Chocolates Estoril (`chocolates-estoril`).
- Autenticação: Edge Function `estoril-access`; convites individuais de uso único, hash no banco, cadastro com nome e senha própria e identificador de login.
- Cada pessoa enxerga o espaço de trabalho compartilhado; as tarefas e metas podem ter responsáveis específicos.
- Não utilizar o projeto Supabase financeiro da Tri Digital.

## Arquivos
- `index.html`: protótipo visual responsivo. Os cadastros e indicadores apresentados são dados fictícios locais, apenas para demonstração; ainda não são sincronizados com o banco.
- `supabase-schema.sql`: estrutura inicial de operação e estoque.
- `company-management.sql`: estrutura complementar de equipe, convites, tarefas, metas, financeiro e calendário.

## Próximas etapas
1. Conectar o frontend ao Supabase e substituir os dados locais de demonstração por consultas autenticadas.
2. Criar interface de administração para emitir, atribuir função e revogar convites.
3. Refinar permissões por perfil e aprovações financeiras.
4. Publicar o ambiente de demonstração e validar com a equipe Estoril.
5. Configurar armazenamento de documentos e anexos.

**Importante:** não cadastrar informações operacionais reais no protótipo local. A versão apresentada ainda não é o sistema operacional final.
