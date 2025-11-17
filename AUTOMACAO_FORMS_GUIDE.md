# 🤖 Guia Completo - Automação 100% Automática de Forms

## ✅ STATUS: AUTOMAÇÃO ATIVA!

Sua plataforma agora processa submissions AUTOMATICAMENTE quando `passed = true`!

---

## 🎯 Como Funciona

### Sistema Híbrido - Dupla Proteção

Você tem **2 métodos de automação** trabalhando juntos:

#### 1. **Polling Automático** 🔄 (JÁ ATIVO!)
- ✅ **Status**: Rodando agora!
- ⏱️ **Intervalo**: A cada 5 minutos
- 📊 **Limite**: 10 submissions por rodada
- 🎯 **Funcionamento**: Sistema verifica automaticamente se há submissions pendentes e processa

#### 2. **Webhook do Supabase** ⚡ (Opcional - Instantâneo)
- ⚡ **Velocidade**: < 1 segundo
- 🎯 **Trigger**: Quando `passed` muda de `false` para `true`
- ⚙️ **Configuração**: Requer setup no painel do Supabase (veja seção abaixo)

---

## 🚀 Logs da Automação

Quando o servidor inicia, você verá:

```
🚀 Iniciando automação de forms...
🚀 [AUTOMAÇÃO] Iniciando worker automático
   Intervalo: 5 minutos
   Tenant ID: 00000000-0000-0000-0000-000000000001
   Limite por rodada: 10
✅ [AUTOMAÇÃO] Worker iniciado com sucesso
```

A cada 5 minutos (ou quando há submissions):

```
🤖 [AUTOMAÇÃO] Iniciando processamento automático de submissions pendentes...
✅ Buscadas 4 submissions aprovadas
🔄 Iniciando processamento da submission: xxx para tenant: xxx
✅ CPF extraído de contact_cpf: 145...
✅ CPF válido encontrado, iniciando consulta de compliance...
✅ Cache HIT - Economia: R$ 0,05-0,07
✅ Submission processada com sucesso: xxx - Status: approved
✅ [AUTOMAÇÃO] Processamento concluído: 1 sucesso, 0 falhas de 1 total
```

---

## 📊 O Que o Sistema Faz Automaticamente

Para cada submission com `passed = true`:

1. ✅ **Busca a submission** no Supabase do cliente
2. ✅ **Extrai o CPF** de `contact_cpf` ou do JSON `answers`
3. ✅ **Valida o CPF** (dígitos verificadores)
4. ✅ **Consulta Bigdatacorp** (ou usa cache se disponível)
5. ✅ **Salva resultado** no Supabase Master (tabela `datacorp_checks`)
6. ✅ **Registra tracking** (tabela `form_submissions_compliance_tracking`)
7. ✅ **Aparece no histórico** (`/history`)

**Tudo isso SEM você precisar fazer NADA!** 🎉

---

## ⚙️ Configurações da Automação

### Ver Status Atual

**Via Logs:**
- Abra o console do Replit
- Procure por "🤖 [AUTOMAÇÃO]"

**Via API:**
```bash
curl https://seu-dominio.repl.co/api/automation/status
```

**Resposta:**
```json
{
  "isRunning": true,
  "isProcessing": false,
  "config": {
    "enabled": true,
    "pollingIntervalMinutes": 5,
    "tenantId": "00000000-0000-0000-0000-000000000001",
    "userId": "00000000-0000-0000-0000-000000000099",
    "limit": 10
  },
  "nextRunIn": "5 minutos"
}
```

### Mudar Intervalo de Processamento

**Para processar a cada 3 minutos:**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "pollingIntervalMinutes": 3
  }'
```

**Para processar a cada 1 minuto (mais rápido):**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "pollingIntervalMinutes": 1
  }'
```

**⚠️ Atenção:** Intervalos muito curtos (< 1 minuto) aumentam o uso de recursos.

### Processar Mais Submissions Por Vez

**Aumentar limite para 50 submissions por rodada:**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "limit": 50
  }'
```

### Pausar/Retomar Automação

**Pausar:**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": false
  }'
```

**Retomar:**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": true
  }'
```

### Executar Processamento Manualmente AGORA

Se quiser forçar o processamento imediatamente (sem esperar 5 minutos):

```bash
curl -X POST https://seu-dominio.repl.co/api/automation/run-now
```

**Resposta:**
```json
{
  "success": true,
  "message": "Job executado manualmente",
  "result": {
    "total": 4,
    "processed": 2,
    "failed": 2,
    "results": [...]
  }
}
```

---

## ⚡ Webhook Instantâneo (Opcional)

Se você quer processamento **INSTANTÂNEO** (< 1 segundo) ao invés de esperar 5 minutos:

### Passo 1: Obter URL do Webhook

Sua URL do webhook é:
```
https://SEU-DOMINIO-REPLIT.repl.co/api/webhook/forms-approved
```

**Como descobrir seu domínio:**
1. Abra o preview do site no Replit
2. Copie a URL (ex: `https://rest-express-username.repl.co`)
3. Adicione `/api/webhook/forms-approved` no final

### Passo 2: Configurar no Supabase

1. **Acesse o painel do Supabase** onde está `form_submissions`
2. **Vá em "Database" → "Webhooks"**
3. **Clique em "Create a new hook"**
4. **Configure:**
   - **Name**: `Forms Approved Automation`
   - **Table**: `form_submissions`
   - **Events**: Marque `INSERT` e `UPDATE`
   - **Type**: `HTTP Request`
   - **Method**: `POST`
   - **URL**: Sua URL completa do webhook
   - **Headers**: `Content-Type: application/json`

5. **Clique em "Create webhook"**

### Passo 3: Testar

1. No Supabase, atualize uma submission mudando `passed` de `false` para `true`
2. Nos logs do Replit, você verá **IMEDIATAMENTE**:

```
📩 Webhook recebido: { type: 'UPDATE', table: 'form_submissions', recordId: '...' }
✅ Submission aprovada detectada! Processando automaticamente...
   Submission ID: xxx
   Nome: João Silva
   Email: joao@email.com
✅ [WEBHOOK] Submission xxx processada com sucesso
```

**Velocidade:** Processamento completo em < 1 segundo! ⚡

---

## 🔍 Monitoramento

### Indicadores de Sucesso

**Polling funcionando:**
```
🤖 [AUTOMAÇÃO] Iniciando processamento automático...
✅ [AUTOMAÇÃO] Processamento concluído: X sucesso, Y falhas
```

**Webhook funcionando:**
```
📩 Webhook recebido
✅ Submission aprovada detectada!
✅ [WEBHOOK] Submission xxx processada com sucesso
```

**Compliance salvo:**
```
💾 Salvo no Supabase MESTRE | Check ID: xxx | Status: approved | Custo: R$ 0,05
```

### Troubleshooting

**"Nenhuma submission pendente"**
- ✅ Normal! Significa que não há submissions com `passed = true` não processadas
- Logs: `ℹ️ [AUTOMAÇÃO] Nenhuma submission pendente para processar`

**"CPF não encontrado"**
- ⚠️ A submission não tem CPF válido em `contact_cpf` ou `answers`
- Verifique se o formulário está coletando o CPF corretamente

**"Erro ao buscar tracking data: Could not find the table"**
- ⚠️ Tabela de tracking não foi criada no Supabase Master
- **Solução**: Execute o SQL do arquivo `CREATE_FORMS_TRACKING_TABLE.sql`
- **Nota**: O sistema continua funcionando mesmo sem esta tabela, mas não rastreia status

**"Cache HIT"**
- ✅ Excelente! CPF já foi consultado antes
- Economia: R$ 0,05-0,07 por consulta
- Sistema reutiliza resultado existente

---

## 📈 Estatísticas de Processamento

A cada rodada de processamento, você verá:

```
✅ [AUTOMAÇÃO] Processamento concluído: 3 sucesso, 1 falhas de 4 total
```

**Sucesso**: Submission processada e salva no Master  
**Falhas**: CPF inválido, ausente ou erro na API  
**Total**: Quantas submissions foram tentadas

---

## 🎯 Comparação dos Métodos

| Método | Velocidade | Configuração | Status |
|--------|-----------|--------------|--------|
| **Polling** | 1-5 minutos | ✅ Automático | 🟢 ATIVO |
| **Webhook** | < 1 segundo | Requer setup Supabase | 🔵 Opcional |
| **Manual** | Imediato | Clicar botão `/forms` | 🟡 Disponível |

---

## ✅ Checklist de Configuração

- [x] ✅ Automação de polling instalada e ativa (5 minutos)
- [x] ✅ Endpoints de controle criados (`/api/automation/*`)
- [x] ✅ Worker iniciando automaticamente com o servidor
- [ ] ⏳ Webhook do Supabase (opcional - requer configuração manual)
- [ ] ⏳ Tabela de tracking no Supabase Master (arquivo SQL criado)

---

## 🆘 Suporte

**Ver documentação completa do webhook:**
- Arquivo: `WEBHOOK_SETUP_GUIDE.md`

**Executar SQL para tracking:**
- Arquivo: `CREATE_FORMS_TRACKING_TABLE.sql`
- Execute no painel do Supabase Master

**Precisa de ajuda?**
- Verifique os logs do servidor
- Use `curl https://seu-dominio.repl.co/api/automation/status` para diagnóstico
- Force execução manual: `curl -X POST https://seu-dominio.repl.co/api/automation/run-now`

---

## 🎉 Resumo

**AUTOMAÇÃO 100% ATIVA!**

✅ Polling rodando a cada 5 minutos  
✅ Processamento automático de submissions aprovadas  
✅ Consulta Bigdatacorp automaticamente  
✅ Salva resultados no Supabase Master  
✅ Aparece no histórico automaticamente  

**Você não precisa fazer NADA! Apenas aprove submissions (`passed = true`) e o sistema faz o resto! 🚀**
