# Nexus Compliance Platform

Sistema multi-tenant para consulta de processos judiciais via API Bigdatacorp, com cache inteligente e análise automática de risco jurídico.

## 🚀 Setup Rápido no Replit

### ⚠️ IMPORTANTE: Configure os Secrets ANTES de executar!

Este projeto requer **7 secrets obrigatórios** para funcionar. Configure-os AGORA:

#### 1️⃣ Provisione o Database PostgreSQL
1. Clique em "Database" → "PostgreSQL"
2. O `DATABASE_URL` será criado automaticamente ✅

#### 2️⃣ Configure os Secrets Obrigatórios
Abra a aba "Secrets" (🔒) e adicione:

**Bigdatacorp API** (obtenha em https://plataforma.bigdatacorp.com.br):
```
TOKEN_ID = [seu token ID]
CHAVE_TOKEN = [sua chave token]
```

**Supabase Master** (obtenha em https://supabase.com → Settings → API):
```
SUPABASE_MASTER_URL = https://seu-projeto.supabase.co
SUPABASE_MASTER_SERVICE_ROLE_KEY = [service role key]
VITE_SUPABASE_MASTER_URL = https://seu-projeto.supabase.co
VITE_SUPABASE_MASTER_ANON_KEY = [anon key]
```

**Encryption Key** (gere 32 caracteres):
```
ENCRYPTION_KEY = [32 caracteres exatos]
```

#### 3️⃣ Execute o Setup
```bash
npm install
npm run db:push
npm run dev
```

#### 4️⃣ Configure o Supabase Master
Execute o SQL no Supabase: `docs/supabase-master-setup.sql`

---

## 📖 Documentação Completa

- **[SECRETS_SETUP.md](SECRETS_SETUP.md)** - Guia detalhado de configuração de secrets
- **[.env.example](.env.example)** - Template de todas as variáveis de ambiente
- **[replit.md](replit.md)** - Documentação completa do projeto

---

## ✨ Funcionalidades

### Core
- ✅ **Consulta de CPF** via Bigdatacorp API
- ✅ **Cache Global Multi-Tenant** (economia até 100%)
- ✅ **Criptografia AES-256** de dados sensíveis
- ✅ **Análise Automática de Risco** (score 0-10)
- ✅ **Row Level Security (RLS)** para isolamento de tenants

### Segurança
- 🔒 CPFs **nunca** armazenados em texto plano
- 🔒 SHA-256 para hash de cache
- 🔒 AES-256 para auditoria
- 🔒 Isolamento completo entre tenants

### Automação (Opcional)
- ⚙️ Processamento automático de formulários aprovados
- ⚙️ Integração com Supabase do cliente

---

## 🏗️ Arquitetura

**Frontend:**
- React 18 + TypeScript
- Vite + TailwindCSS
- shadcn/ui components

**Backend:**
- Node.js + Express + TypeScript
- Drizzle ORM + PostgreSQL
- Supabase para cache global

**APIs:**
- Bigdatacorp (consultas judiciais)
- Supabase Master (cache multi-tenant)
- Supabase Cliente (opcional - automação)

---

## 📊 Endpoints Principais

```
GET  /api/health                    - Health check
POST /api/compliance/check          - Consultar CPF
GET  /api/compliance/history        - Histórico de consultas
GET  /api/compliance/stats          - Estatísticas agregadas
GET  /api/forms/submissions         - Submissions para processar
```

---

## 🔑 Secrets Necessários

| Secret | Categoria | Obrigatório | Onde obter |
|--------|-----------|-------------|------------|
| `DATABASE_URL` | Database | ✅ Sim | Replit (automático) |
| `TOKEN_ID` | Bigdatacorp | ✅ Sim | plataforma.bigdatacorp.com.br |
| `CHAVE_TOKEN` | Bigdatacorp | ✅ Sim | plataforma.bigdatacorp.com.br |
| `SUPABASE_MASTER_URL` | Backend | ✅ Sim | supabase.com |
| `SUPABASE_MASTER_SERVICE_ROLE_KEY` | Backend | ✅ Sim | supabase.com |
| `VITE_SUPABASE_MASTER_URL` | Frontend | ✅ Sim | supabase.com |
| `VITE_SUPABASE_MASTER_ANON_KEY` | Frontend | ✅ Sim | supabase.com |
| `ENCRYPTION_KEY` | Segurança | ✅ Sim | Gerar 32 chars |
| `REACT_APP_SUPABASE_URL` | Automação | ⚪ Opcional | supabase.com cliente |
| `REACT_APP_SUPABASE_ANON_KEY` | Automação | ⚪ Opcional | supabase.com cliente |

---

## 🆘 Resolução de Problemas

**Erro: "Bigdatacorp não configurado"**
→ Configure `TOKEN_ID` e `CHAVE_TOKEN` nos Secrets

**Erro: "Supabase not configured"**
→ Configure os 4 secrets do Supabase Master

**Erro: "ENCRYPTION_KEY must be 32 characters"**
→ Gere uma chave de exatamente 32 caracteres

**Página de histórico vazia**
→ Verifique se o Supabase Master está configurado e as tabelas criadas

**Automação de forms desabilitada**
→ Normal! Configure `REACT_APP_SUPABASE_URL` apenas se precisar

---

## 📝 Scripts Disponíveis

```bash
npm run dev          # Desenvolvimento (porta 5000)
npm run build        # Build para produção
npm start            # Servidor de produção
npm run db:push      # Sincronizar schema do banco
npm run check        # Type checking
```

---

## 🚀 Deploy

Configurado para **Replit Autoscale** (stateless):
- Build: `npm run build`
- Run: `npm start`

Para publicar, clique em "Deploy" no Replit.

---

## 📄 Licença

MIT

---

## 🤝 Suporte

Para configuração completa, consulte:
- [SECRETS_SETUP.md](SECRETS_SETUP.md) - Guia passo a passo
- [replit.md](replit.md) - Documentação técnica completa
- [.env.example](.env.example) - Template de configuração
