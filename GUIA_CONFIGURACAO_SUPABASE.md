# 🚀 Guia Completo: Configurar Supabase no Nexus Compliance Platform

## 📋 RESUMO

Este guia mostra **PASSO A PASSO** como migrar do PostgreSQL do Replit para o Supabase, que é muito mais adequado para produção com múltiplos usuários.

---

## 🎯 PASSO 1: CRIAR PROJETO NO SUPABASE

### 1.1 Criar conta e projeto

1. Acesse: https://supabase.com
2. Clique em **"Start your project"** ou **"Sign in"** se já tiver conta
3. Crie um novo projeto:
   - **Nome do projeto**: `nexus-compliance` (ou nome de sua preferência)
   - **Database Password**: Crie uma senha forte e **ANOTE** (você vai precisar!)
   - **Region**: Escolha `South America (São Paulo)` para menor latência
   - **Pricing Plan**: Free tier é suficiente para começar
4. Aguarde 2-3 minutos enquanto o Supabase provisiona seu banco

---

## 🗄️ PASSO 2: EXECUTAR O SQL NO SUPABASE

### 2.1 Abrir SQL Editor

1. No painel do Supabase, clique em **"SQL Editor"** no menu lateral esquerdo
2. Clique no botão **"+ New query"**

### 2.2 Executar o setup completo

1. Abra o arquivo **`SETUP_SUPABASE_COMPLETO.sql`** neste projeto
2. **COPIE TODO O CONTEÚDO** (Ctrl+A, Ctrl+C)
3. **COLE** no SQL Editor do Supabase (Ctrl+V)
4. Clique no botão **"Run"** (ou pressione Ctrl+Enter)
5. Aguarde a execução (deve levar 5-10 segundos)

### 2.3 Verificar sucesso

Você deve ver mensagens de sucesso no final, incluindo:
- ✓ Tabelas criadas: 3
- ✓ Políticas RLS criadas
- ✓ Índices criados
- 🎉 Mensagem final de sucesso

Se houver erros, leia a mensagem e me avise para te ajudar!

---

## 🔑 PASSO 3: OBTER AS CREDENCIAIS DO SUPABASE

### 3.1 Obter URL do Supabase

1. No Supabase, clique em **"Settings"** (ícone de engrenagem) no menu lateral
2. Clique em **"API"**
3. Na seção **"Project URL"**, copie a URL:
   ```
   https://xxxxxxxxxxx.supabase.co
   ```
4. **ANOTE** esta URL - você vai precisar!

### 3.2 Obter Service Role Key (Chave Secreta)

**⚠️ IMPORTANTE**: Esta chave é SECRETA e tem acesso total ao banco!

1. Ainda na página **"API"**
2. Role até a seção **"Project API keys"**
3. Localize a chave **"service_role"** (NÃO use a "anon public")
4. Clique em **"Reveal"** para mostrar a chave
5. Clique em **"Copy"** para copiar
6. **ANOTE** esta chave - você vai precisar!

A chave terá este formato:
```
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6...
```

### 3.3 Obter Connection String (Opcional - para acesso direto)

**Se quiser acesso direto ao PostgreSQL** (além da API do Supabase):

1. Volte em **"Settings"** > **"Database"**
2. Role até **"Connection string"**
3. Escolha **"Transaction"** (NÃO use Pooler)
4. Copie a string e substitua `[YOUR-PASSWORD]` pela senha do Passo 1.1

Exemplo:
```
postgresql://postgres.abc123:[SENHA]@db.xxxxxxxxxxx.supabase.co:5432/postgres
```

---

## ⚙️ PASSO 4: CONFIGURAR NO REPLIT

### 4.1 Adicionar variáveis de ambiente

**Opção A: USAR SUPABASE COMO BANCO PRINCIPAL (Recomendado)**

1. No Replit, clique na aba **"Secrets"** (ícone de cadeado) no menu lateral esquerdo
2. Clique em **"Edit as JSON"**
3. Configure DUAS variáveis:

```json
{
  "SUPABASE_MASTER_URL": "https://xxxxxxxxxxx.supabase.co",
  "SUPABASE_MASTER_SERVICE_ROLE_KEY": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**Valores**:
- `SUPABASE_MASTER_URL`: A URL do projeto (copiada no Passo 3.1)
- `SUPABASE_MASTER_SERVICE_ROLE_KEY`: A service_role key (copiada no Passo 3.2)

4. Clique em **"Save"**

**Opção B: USAR AMBOS (Supabase + PostgreSQL local)**

Se quiser usar o Supabase para cache E manter o PostgreSQL local:

```json
{
  "DATABASE_URL": "postgresql://...",
  "SUPABASE_MASTER_URL": "https://xxxxxxxxxxx.supabase.co",
  "SUPABASE_MASTER_SERVICE_ROLE_KEY": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**Recomendação**: Use a **Opção A** - é mais simples e adequada para produção!

---

## 🔄 PASSO 5: REINICIAR O SERVIDOR

### 5.1 Reiniciar workflow

1. No Replit, pare o servidor atual se estiver rodando
2. Execute novamente:
   ```bash
   npm run dev
   ```
3. Aguarde o servidor iniciar

### 5.2 Verificar se funcionou

Você deve ver no console:
```
✓ Demo tenant created successfully
serving on port 5000
```

Se aparecer erro de conexão, verifique se:
- A senha na connection string está correta
- Você copiou a connection string completa
- O Supabase está online (verifique no dashboard)

---

## ✅ PASSO 6: TESTAR A APLICAÇÃO

### 6.1 Abrir a aplicação

1. Clique no preview do Replit ou abra a URL do seu projeto
2. Você deve ver a interface do Nexus Compliance

### 6.2 Fazer uma consulta de teste

1. Digite um CPF válido (exemplo: `123.456.789-09`)
2. Clique em **"Consultar Processos"**
3. A consulta deve funcionar normalmente

### 6.3 Verificar no Supabase

1. No Supabase, vá em **"Table Editor"**
2. Clique na tabela **`datacorp_checks`**
3. Você deve ver os registros de consultas aparecendo aqui!

---

## 🎉 PRONTO! SEU SISTEMA ESTÁ USANDO SUPABASE

### Benefícios que você ganhou:

✅ **Escalabilidade**: Suporta milhares de usuários simultâneos
✅ **Performance**: Banco otimizado com índices e cache
✅ **Segurança**: Row Level Security (RLS) protege dados por tenant
✅ **Backup automático**: Supabase faz backups diários
✅ **Monitoramento**: Dashboards de performance incluídos
✅ **Grátis**: 500MB de banco + 2GB de largura de banda/mês

---

## 🔧 CONFIGURAÇÕES AVANÇADAS (OPCIONAL)

### Configurar limpeza automática de cache expirado

Para economizar espaço, você pode configurar uma função cron no Supabase:

1. No Supabase, vá em **"Database"** > **"Cron Jobs"**
2. Crie um novo job:
   ```sql
   SELECT cron.schedule(
     'cleanup-expired-checks',
     '0 3 * * *',  -- Todo dia às 3h da manhã
     $$SELECT cleanup_expired_checks()$$
   );
   ```

Isso remove automaticamente consultas expiradas há mais de 90 dias.

### Monitorar custos e uso

1. Vá em **"Settings"** > **"Usage"**
2. Monitore:
   - Database size
   - Bandwidth
   - Number of requests

---

## ❓ PROBLEMAS COMUNS

### Erro: "password authentication failed"
**Solução**: Verifique se a senha na connection string está correta

### Erro: "relation 'datacorp_checks' does not exist"
**Solução**: Execute o SQL do Passo 2 novamente no SQL Editor

### Erro: "too many connections"
**Solução**: Use a connection string do tipo "Transaction", não "Session"

### Aplicação muito lenta
**Solução**: Verifique se escolheu a região mais próxima (São Paulo)

---

## 📞 SUPORTE

Se tiver problemas:
1. Verifique os logs do Replit
2. Verifique os logs do Supabase (Database > Logs)
3. Me pergunte - estou aqui para ajudar!

---

## 🔐 SEGURANÇA

**NUNCA compartilhe**:
- ❌ Sua connection string (contém a senha!)
- ❌ Sua senha do Supabase
- ❌ Suas API keys

**Sempre use**:
- ✅ Variáveis de ambiente (Secrets no Replit)
- ✅ Senhas fortes
- ✅ Row Level Security (já configurado!)

---

**Última atualização**: 14 de novembro de 2025
**Versão**: 1.0
**Status**: ✅ Testado e funcionando
