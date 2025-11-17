# Guia de Configuração - Automação 100% Automática

## 🎯 Visão Geral

O sistema agora possui **automação 100% automática** usando dois métodos:

### 1. **Webhook do Supabase** ⚡ (Instantâneo - Recomendado)
- Quando `passed = true` em uma submission → Dispara processamento IMEDIATO
- Latência: < 1 segundo
- Configuração: Requer setup no painel do Supabase

### 2. **Polling Automático** 🔄 (Backup)
- Verifica submissions pendentes a cada 5 minutos
- Não requer configuração adicional
- Já está ATIVO e funcionando!

---

## 🚀 Método 1: Webhook do Supabase (Instantâneo)

### Passo 1: Obter URL do Webhook

A URL do webhook é:
```
https://SEU-DOMINIO-REPLIT.repl.co/api/webhook/forms-approved
```

**Onde encontrar seu domínio:**
- No Replit, vá em "Webview" (preview do site)
- Copie a URL que aparece (ex: `https://workspace-username.repl.co`)
- Adicione `/api/webhook/forms-approved` no final

**Exemplo completo:**
```
https://rest-express-username.repl.co/api/webhook/forms-approved
```

### Passo 2: Configurar Webhook no Supabase

1. **Acesse o painel do Supabase** onde está sua tabela `form_submissions`

2. **Vá em "Database" → "Webhooks"** no menu lateral

3. **Clique em "Create a new hook"** (ou "Enable Webhooks" se for a primeira vez)

4. **Configure o webhook:**

```
Name: Forms Approved Automation
Table: form_submissions
Events: INSERT, UPDATE
Type: HTTP Request
Method: POST
URL: https://SEU-DOMINIO-REPLIT.repl.co/api/webhook/forms-approved
HTTP Headers:
  Content-Type: application/json
```

5. **Clique em "Create webhook"**

### Passo 3: Testar o Webhook

1. No seu dashboard de formulários, crie uma nova submission ou
2. Atualize uma submission existente mudando `passed` de `false` para `true`

**O que deve acontecer:**
- ⚡ Webhook dispara em < 1 segundo
- 🔄 Sistema processa automaticamente
- ✅ Consulta Bigdatacorp
- 💾 Salva no Supabase Master
- 📊 Aparece no histórico

**Verificar logs:**
Nos logs do Replit, você verá:
```
📩 Webhook recebido: { type: 'UPDATE', table: 'form_submissions', recordId: '...' }
✅ Submission aprovada detectada! Processando automaticamente...
✅ [WEBHOOK] Submission xxx processada com sucesso
```

---

## 🔄 Método 2: Polling Automático (Já Ativo!)

**Configuração Padrão:**
- ✅ **Status**: Ativo automaticamente quando Supabase do cliente está configurado
- ⏱️ **Intervalo**: A cada 5 minutos
- 📊 **Limite**: 10 submissions por rodada
- 🎯 **Tenant**: Demo tenant (pode ser configurado)

### Como Funciona

1. A cada 5 minutos, o sistema:
   - Busca submissions com `passed = true`
   - Verifica se já foram processadas
   - Processa automaticamente as pendentes

2. Logs mostram:
```
🤖 [AUTOMAÇÃO] Iniciando processamento automático de submissions pendentes...
✅ [AUTOMAÇÃO] Processamento concluído: 2 sucesso, 0 falhas de 2 total
```

### Configurar Intervalo Personalizado

**Via API:**
```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": true,
    "pollingIntervalMinutes": 3,
    "limit": 20
  }'
```

**Parâmetros:**
- `enabled`: `true` ou `false` (ativar/desativar)
- `pollingIntervalMinutes`: intervalo em minutos (padrão: 5)
- `limit`: máximo de submissions por rodada (padrão: 10)
- `tenantId`: UUID do tenant (opcional)
- `userId`: UUID do usuário (opcional)

---

## 📊 Endpoints de Controle da Automação

### 1. Ver Status da Automação
```bash
GET /api/automation/status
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

### 2. Atualizar Configuração
```bash
POST /api/automation/config
Content-Type: application/json

{
  "enabled": true,
  "pollingIntervalMinutes": 3,
  "limit": 20
}
```

### 3. Executar Manualmente Agora
```bash
POST /api/automation/run-now
```

**Resposta:**
```json
{
  "success": true,
  "message": "Job executado manualmente",
  "result": {
    "total": 5,
    "processed": 4,
    "failed": 1,
    "results": [...]
  }
}
```

---

## 🔍 Troubleshooting

### Webhook não está disparando

1. **Verifique a URL** no Supabase:
   - Deve ser HTTPS (Replit fornece automaticamente)
   - Deve incluir `/api/webhook/forms-approved` no final
   - Teste no navegador: deve retornar erro 400 (normal, pois precisa de payload)

2. **Verifique os logs do Supabase:**
   - Vá em "Database" → "Webhooks"
   - Clique no webhook criado
   - Veja "Recent deliveries" para ver se há erros

3. **Verifique os logs do Replit:**
   - Procure por `📩 Webhook recebido`
   - Se não aparecer, o webhook não está chegando

### Polling não está funcionando

1. **Verifique se o Supabase do cliente está configurado:**
   ```bash
   # Deve haver estas secrets:
   REACT_APP_SUPABASE_URL
   REACT_APP_SUPABASE_ANON_KEY
   ```

2. **Verifique os logs do servidor:**
   ```bash
   # Deve aparecer ao iniciar:
   🚀 Iniciando automação de forms...
   🚀 [AUTOMAÇÃO] Iniciando worker automático
   ```

3. **Verifique o status:**
   ```bash
   curl https://seu-dominio.repl.co/api/automation/status
   ```

### Submissions não estão sendo processadas

1. **Verifique se há submissions pendentes:**
   - Acesse `/forms` no dashboard
   - Deve mostrar submissions com status "Pendente"

2. **Verifique se o CPF está válido:**
   - CPF deve estar no campo `contact_cpf` ou
   - Dentro do JSON `answers` em campos como `cpf`, `documento`, etc.

3. **Execute manualmente:**
   ```bash
   curl -X POST https://seu-dominio.repl.co/api/automation/run-now
   ```

---

## ⚙️ Configurações Avançadas

### Desabilitar Polling (usar apenas Webhook)

```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{"enabled": false}'
```

### Aumentar Frequência do Polling

Para processar mais rápido (a cada 1 minuto):

```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{"pollingIntervalMinutes": 1}'
```

**⚠️ Atenção:** Intervalos muito curtos (< 1 minuto) podem aumentar o uso de recursos.

### Processar Mais Submissions Por Rodada

```bash
curl -X POST https://seu-dominio.repl.co/api/automation/config \
  -H "Content-Type: application/json" \
  -d '{"limit": 50}'
```

---

## 📈 Monitoramento

### Logs a Observar

**Webhook funcionando:**
```
📩 Webhook recebido: { type: 'UPDATE', table: 'form_submissions', recordId: '...' }
✅ Submission aprovada detectada! Processando automaticamente...
🔄 Iniciando processamento da submission: xxx para tenant: xxx
✅ CPF válido encontrado, iniciando consulta de compliance...
💾 Salvo no Supabase MESTRE | Check ID: xxx | Status: approved
✅ [WEBHOOK] Submission xxx processada com sucesso
```

**Polling funcionando:**
```
🤖 [AUTOMAÇÃO] Iniciando processamento automático de submissions pendentes...
✅ [AUTOMAÇÃO] Processamento concluído: 2 sucesso, 0 falhas de 2 total
```

---

## 🎯 Resumo

| Método | Velocidade | Configuração | Recomendação |
|--------|-----------|--------------|--------------|
| **Webhook** | < 1 segundo | Requer setup no Supabase | ⭐ Recomendado para produção |
| **Polling** | 1-5 minutos | Automático | ✅ Bom como backup |
| **Ambos** | Instantâneo + Backup | Webhook + Polling | 🏆 **Melhor opção!** |

**Recomendação Final:** Configure o webhook para processamento instantâneo e mantenha o polling ativo como backup. Assim você tem o melhor dos dois mundos! 🚀
