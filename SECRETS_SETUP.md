# 🔐 Configuração de Secrets - Nexus Compliance Platform

Este guia explica **TODOS os secrets necessários** para configurar a plataforma Nexus Compliance após importar do GitHub.

## 📋 Checklist Rápido

Na hora de importar/configurar o projeto, você precisará dos seguintes secrets:

### ✅ Obrigatórios (Sistema não funciona sem eles)
- [ ] `TOKEN_ID` - Bigdatacorp API
- [ ] `CHAVE_TOKEN` - Bigdatacorp API
- [ ] `SUPABASE_MASTER_URL` - Backend cache global
- [ ] `SUPABASE_MASTER_SERVICE_ROLE_KEY` - Backend cache global
- [ ] `VITE_SUPABASE_MASTER_URL` - Frontend autenticação
- [ ] `VITE_SUPABASE_MASTER_ANON_KEY` - Frontend autenticação
- [ ] `ENCRYPTION_KEY` - Criptografia de CPFs (32 caracteres)

### 🔵 Automático (Criado pelo Replit)
- [ ] `DATABASE_URL` - PostgreSQL local (provisionado automaticamente)

### ⚪ Opcional (Recursos extras)
- [ ] `REACT_APP_SUPABASE_URL` - Automação de forms (opcional)
- [ ] `REACT_APP_SUPABASE_ANON_KEY` - Automação de forms (opcional)

---

## 🚀 Guia Passo a Passo

### 1️⃣ Database PostgreSQL (Automático)
**Ação:** Provisione um banco PostgreSQL no Replit
- Clique em "Database" no menu lateral
- Selecione "PostgreSQL"
- O `DATABASE_URL` será criado automaticamente

✅ **Não precisa configurar manualmente!**

---

### 2️⃣ Bigdatacorp API (Obrigatório)

**Onde obter:**
1. Acesse: https://plataforma.bigdatacorp.com.br
2. Faça login na sua conta
3. Vá em "API" ou "Credenciais"
4. Copie seu `TOKEN_ID` e `CHAVE_TOKEN`

**Como configurar no Replit:**
```
1. Abra a aba "Secrets" (ícone de cadeado)
2. Adicione:
   - Key: TOKEN_ID | Value: [seu token ID]
   - Key: CHAVE_TOKEN | Value: [sua chave token]
```

⚠️ **Sem isso, não será possível consultar CPFs!**

---

### 3️⃣ Supabase Master (Obrigatório)

**Onde obter:**
1. Acesse: https://supabase.com
2. Crie um novo projeto (ou use existente)
3. Vá em "Settings" → "API"
4. Copie:
   - **Project URL** (ex: https://abc123.supabase.co)
   - **Service Role Key** (secret - backend)
   - **Anon Public Key** (public - frontend)

**Como configurar no Replit:**
```
1. Abra "Secrets"
2. Adicione BACKEND (4 secrets):
   - Key: SUPABASE_MASTER_URL | Value: https://seu-projeto.supabase.co
   - Key: SUPABASE_MASTER_SERVICE_ROLE_KEY | Value: [service role key]
   
3. Adicione FRONTEND (2 secrets):
   - Key: VITE_SUPABASE_MASTER_URL | Value: https://seu-projeto.supabase.co
   - Key: VITE_SUPABASE_MASTER_ANON_KEY | Value: [anon key]
```

**Execute o SQL no Supabase:**
Após configurar, execute o arquivo `docs/supabase-master-setup.sql` no SQL Editor do Supabase para criar as tabelas necessárias.

⚠️ **Sem isso, o cache global e autenticação não funcionam!**

---

### 4️⃣ Encryption Key (Obrigatório)

**Como gerar uma chave de 32 caracteres:**

**Opção A - Automático (Linux/Mac):**
```bash
openssl rand -base64 32 | cut -c1-32
```

**Opção B - Manual:**
Crie uma string de EXATAMENTE 32 caracteres, por exemplo:
```
MyS3cr3tK3y!2024#Compl1anc3!!
```

**Como configurar no Replit:**
```
1. Abra "Secrets"
2. Adicione:
   - Key: ENCRYPTION_KEY | Value: [sua chave de 32 caracteres]
```

⚠️ **Essencial para criptografia AES-256 dos CPFs!**

---

### 5️⃣ Supabase Cliente (Opcional - Automação de Forms)

**Quando usar:**
- Você tem um Supabase separado para armazenar submissions de formulários
- Quer processar automaticamente CPFs de formulários aprovados

**Como configurar no Replit:**
```
1. Abra "Secrets"
2. Adicione:
   - Key: REACT_APP_SUPABASE_URL | Value: https://cliente-projeto.supabase.co
   - Key: REACT_APP_SUPABASE_ANON_KEY | Value: [anon key do cliente]
```

---

## ✅ Verificação Final

Após configurar todos os secrets, reinicie o servidor e verifique:

1. **Health Check:**
   ```
   curl http://localhost:5000/api/health
   ```
   Deve retornar: `{"status":"ok","bigdatacorpConfigured":true}`

2. **Console Logs:**
   - ✅ `Supabase MESTRE conectado`
   - ✅ `serving on port 5000`
   - ✅ Sem mensagens de "não configurado"

3. **Teste no Frontend:**
   - Acesse `/` (Dashboard)
   - Acesse `/history` (deve mostrar consultas)
   - Teste uma consulta de CPF

---

## 🆘 Problemas Comuns

**Erro: "Bigdatacorp não configurado"**
→ Verifique `TOKEN_ID` e `CHAVE_TOKEN` nos Secrets

**Erro: "Supabase not configured"**
→ Verifique os 4 secrets do Supabase Master

**Erro: "ENCRYPTION_KEY must be 32 characters"**
→ Sua chave não tem exatamente 32 caracteres

**Automação de forms desabilitada**
→ Normal! Configure `REACT_APP_SUPABASE_URL` apenas se precisar

---

## 📝 Resumo de Secrets por Categoria

| Secret | Categoria | Obrigatório | Onde obter |
|--------|-----------|-------------|------------|
| `DATABASE_URL` | Database | ✅ Sim | Replit (automático) |
| `TOKEN_ID` | Bigdatacorp | ✅ Sim | plataforma.bigdatacorp.com.br |
| `CHAVE_TOKEN` | Bigdatacorp | ✅ Sim | plataforma.bigdatacorp.com.br |
| `SUPABASE_MASTER_URL` | Supabase Backend | ✅ Sim | supabase.com → Settings → API |
| `SUPABASE_MASTER_SERVICE_ROLE_KEY` | Supabase Backend | ✅ Sim | supabase.com → Settings → API |
| `VITE_SUPABASE_MASTER_URL` | Supabase Frontend | ✅ Sim | supabase.com → Settings → API |
| `VITE_SUPABASE_MASTER_ANON_KEY` | Supabase Frontend | ✅ Sim | supabase.com → Settings → API |
| `ENCRYPTION_KEY` | Segurança | ✅ Sim | Gerar 32 caracteres |
| `REACT_APP_SUPABASE_URL` | Forms (Opcional) | ⚪ Não | supabase.com cliente |
| `REACT_APP_SUPABASE_ANON_KEY` | Forms (Opcional) | ⚪ Não | supabase.com cliente |

---

**💡 Dica:** Copie o arquivo `.env.example` e use-o como referência ao preencher os Secrets no Replit!
