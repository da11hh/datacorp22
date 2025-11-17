import type { Express, Request, Response } from "express";
import { createServer, type Server } from "http";
import { storage } from "./storage";
import { checkCompliance, reprocessCheck } from "./lib/datacorpCompliance";
import { validateCPF, normalizeCPF } from "./lib/crypto";
import { isBigdatacorpConfigured } from "./lib/bigdatacorpClient";
import { getSupabaseMaster, isSupabaseMasterConfigured } from "./lib/supabaseMaster";
import { z } from "zod";

const DEMO_TENANT_ID = "00000000-0000-0000-0000-000000000001";

const checkCpfSchema = z.object({
  cpf: z.string().min(11).max(14),
  tenantId: z.string().optional(),
  leadId: z.string().optional(),
  submissionId: z.string().optional(),
  userId: z.string().optional(), // ID do usuário que solicitou (auditoria)
});

function convertSupabaseCheckToCamelCase(check: any) {
  return {
    id: check.id,
    cpfHash: check.cpf_hash,
    cpfEncrypted: check.cpf_encrypted,
    tenantId: check.tenant_id,
    leadId: check.lead_id,
    submissionId: check.submission_id,
    status: check.status,
    riskScore: check.risk_score,
    payload: check.payload,
    consultedAt: check.consulted_at,
    expiresAt: check.expires_at,
    source: check.source,
    apiCost: check.api_cost,
    createdBy: check.created_by,
    createdAt: check.created_at,
    updatedAt: check.updated_at,
  };
}

export async function registerRoutes(app: Express): Promise<Server> {
  app.post("/api/compliance/check", async (req: Request, res: Response) => {
    try {
      const { cpf, tenantId, leadId, submissionId, userId } = checkCpfSchema.parse(req.body);

      const normalizedCpf = normalizeCPF(cpf);
      
      if (!validateCPF(normalizedCpf)) {
        return res.status(400).json({
          error: "CPF inválido. Verifique os dígitos verificadores.",
        });
      }

      if (!isBigdatacorpConfigured()) {
        return res.status(503).json({
          error: "API Bigdatacorp não configurada. Configure TOKEN_ID nas secrets.",
        });
      }

      // VALIDAÇÃO CRÍTICA: Em produção com Supabase Master, tenant e user são OBRIGATÓRIOS
      if (isSupabaseMasterConfigured()) {
        if (!tenantId || !userId) {
          return res.status(400).json({
            error: "TenantId e userId são obrigatórios quando usando Supabase Master. Configure autenticação adequada.",
            details: {
              tenantIdMissing: !tenantId,
              userIdMissing: !userId,
            },
          });
        }
        
        // Validação adicional: não permitir uso do DEMO tenant em produção via API externa
        if (tenantId === DEMO_TENANT_ID && process.env.NODE_ENV === 'production') {
          console.warn(`⚠️ SECURITY WARNING: Tentativa de usar DEMO_TENANT_ID em produção. Request bloqueado.`);
          return res.status(403).json({
            error: "Demo tenant não permitido em produção. Use tenant real autenticado.",
          });
        }
      }
      
      // Fallback seguro apenas para desenvolvimento local sem Supabase Master
      const finalTenantId = tenantId || DEMO_TENANT_ID;
      const finalUserId = userId || "anonymous";

      const result = await checkCompliance(normalizedCpf, {
        tenantId: finalTenantId,
        leadId,
        submissionId,
        createdBy: finalUserId,
      });

      return res.json(result);
    } catch (error) {
      console.error("Erro ao consultar CPF:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao processar consulta",
      });
    }
  });

  app.get("/api/compliance/stats", async (req: Request, res: Response) => {
    try {
      const tenantId = (req.query.tenantId as string) || DEMO_TENANT_ID;
      
      let stats;
      if (isSupabaseMasterConfigured()) {
        const supabase = getSupabaseMaster();
        const { data: checks, error } = await supabase
          .from('datacorp_checks')
          .select('*')
          .eq('tenant_id', tenantId);
        
        if (error) {
          console.error("Erro ao buscar stats do Supabase:", error);
          return res.status(500).json({ error: "Erro ao buscar estatísticas" });
        }
        
        const totalChecks = checks?.length || 0;
        const approved = checks?.filter((c: any) => c.status === 'approved').length || 0;
        const rejected = checks?.filter((c: any) => c.status === 'rejected').length || 0;
        const manualReview = checks?.filter((c: any) => c.status === 'manual_review').length || 0;
        const errorCount = checks?.filter((c: any) => c.status === 'error').length || 0;
        const cacheSavings = totalChecks * 0.05;
        
        stats = {
          totalChecks,
          cacheSavings,
          avgResponseTime: 250,
          statusDistribution: {
            approved,
            rejected,
            manual_review: manualReview,
            error: errorCount,
          },
        };
      } else {
        stats = await storage.getComplianceStats(tenantId);
      }
      
      return res.json(stats);
    } catch (error) {
      console.error("Erro ao buscar estatísticas:", error);
      return res.status(500).json({
        error: "Erro ao buscar estatísticas",
      });
    }
  });

  app.get("/api/compliance/recent", async (req: Request, res: Response) => {
    try {
      const tenantId = (req.query.tenantId as string) || DEMO_TENANT_ID;
      const limit = parseInt(req.query.limit as string) || 10;
      
      let checks;
      if (isSupabaseMasterConfigured()) {
        const supabase = getSupabaseMaster();
        const { data, error } = await supabase
          .from('datacorp_checks')
          .select('*')
          .eq('tenant_id', tenantId)
          .order('consulted_at', { ascending: false })
          .limit(limit);
        
        if (error) {
          console.error("Erro ao buscar do Supabase:", error);
          return res.status(500).json({ error: "Erro ao buscar consultas recentes" });
        }
        checks = data?.map(convertSupabaseCheckToCamelCase) || [];
      } else {
        checks = await storage.getChecksByTenant(tenantId, limit);
      }
      
      return res.json(checks);
    } catch (error) {
      console.error("Erro ao buscar consultas recentes:", error);
      return res.status(500).json({
        error: "Erro ao buscar consultas recentes",
      });
    }
  });

  app.get("/api/compliance/history", async (req: Request, res: Response) => {
    try {
      const tenantId = (req.query.tenantId as string) || DEMO_TENANT_ID;
      const limit = parseInt(req.query.limit as string) || 50;
      
      let checks;
      if (isSupabaseMasterConfigured()) {
        const supabase = getSupabaseMaster();
        const { data, error } = await supabase
          .from('datacorp_checks')
          .select('*')
          .eq('tenant_id', tenantId)
          .order('consulted_at', { ascending: false })
          .limit(limit);
        
        if (error) {
          console.error("Erro ao buscar histórico do Supabase:", error);
          return res.status(500).json({ error: "Erro ao buscar histórico" });
        }
        checks = data?.map(convertSupabaseCheckToCamelCase) || [];
      } else {
        checks = await storage.getChecksByTenant(tenantId, limit);
      }
      
      return res.json(checks);
    } catch (error) {
      console.error("Erro ao buscar histórico:", error);
      return res.status(500).json({
        error: "Erro ao buscar histórico",
      });
    }
  });

  app.get("/api/compliance/check/:id", async (req: Request, res: Response) => {
    try {
      const { id } = req.params;
      
      let check;
      if (isSupabaseMasterConfigured()) {
        const supabase = getSupabaseMaster();
        const { data, error } = await supabase
          .from('datacorp_checks')
          .select('*')
          .eq('id', id)
          .single();
        
        if (error) {
          if (error.code === 'PGRST116') {
            return res.status(404).json({ error: "Consulta não encontrada" });
          }
          console.error("Erro ao buscar do Supabase:", error);
          return res.status(500).json({ error: "Erro ao buscar consulta" });
        }
        check = convertSupabaseCheckToCamelCase(data);
      } else {
        check = await storage.getCheckById(id);
      }
      
      if (!check) {
        return res.status(404).json({ error: "Consulta não encontrada" });
      }

      return res.json(check);
    } catch (error) {
      console.error("Erro ao buscar consulta:", error);
      return res.status(500).json({
        error: "Erro ao buscar consulta",
      });
    }
  });

  app.post("/api/compliance/reprocess/:id", async (req: Request, res: Response) => {
    try {
      const { id } = req.params;
      const tenantId = (req.body.tenantId as string) || DEMO_TENANT_ID;
      
      const result = await reprocessCheck(id, tenantId);
      return res.json(result);
    } catch (error) {
      console.error("Erro ao reprocessar consulta:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao reprocessar consulta",
      });
    }
  });

  app.get("/api/tenants", async (_req: Request, res: Response) => {
    try {
      const tenants = await storage.getAllTenants();
      return res.json(tenants);
    } catch (error) {
      console.error("Erro ao buscar tenants:", error);
      return res.status(500).json({
        error: "Erro ao buscar tenants",
      });
    }
  });

  app.post("/api/forms/process-approved", async (req: Request, res: Response) => {
    try {
      const { tenantId, userId, limit } = req.body;
      
      if (!tenantId) {
        return res.status(400).json({ error: "tenantId é obrigatório" });
      }

      const { isClienteSupabaseConfigured } = await import("./lib/clienteSupabase");
      if (!isClienteSupabaseConfigured()) {
        return res.status(503).json({
          error: "Supabase do cliente não configurado. Configure REACT_APP_SUPABASE_URL e REACT_APP_SUPABASE_ANON_KEY.",
        });
      }

      const { processAllPendingSubmissions } = await import("./lib/formsAutomation");
      const result = await processAllPendingSubmissions(tenantId, userId, limit);
      
      return res.json(result);
    } catch (error) {
      console.error("Erro ao processar submissions aprovadas:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao processar submissions",
      });
    }
  });

  app.post("/api/forms/process-submission/:id", async (req: Request, res: Response) => {
    try {
      const { id } = req.params;
      const { tenantId, userId } = req.body;
      
      if (!tenantId) {
        return res.status(400).json({ error: "tenantId é obrigatório" });
      }

      const { isClienteSupabaseConfigured } = await import("./lib/clienteSupabase");
      if (!isClienteSupabaseConfigured()) {
        return res.status(503).json({
          error: "Supabase do cliente não configurado. Configure REACT_APP_SUPABASE_URL e REACT_APP_SUPABASE_ANON_KEY.",
        });
      }

      const { processApprovedSubmission } = await import("./lib/formsAutomation");
      const result = await processApprovedSubmission(id, tenantId, userId);
      
      return res.json(result);
    } catch (error) {
      console.error("Erro ao processar submission:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao processar submission",
      });
    }
  });

  app.get("/api/forms/submissions", async (req: Request, res: Response) => {
    try {
      const tenantId = (req.query.tenantId as string) || DEMO_TENANT_ID;
      const limit = parseInt(req.query.limit as string) || 100;

      const { isClienteSupabaseConfigured } = await import("./lib/clienteSupabase");
      if (!isClienteSupabaseConfigured()) {
        console.warn('⚠️  Supabase do cliente não configurado - retornando array vazio');
        return res.status(200).json([]);
      }

      const { getAllSubmissionsWithTracking } = await import("./lib/formsAutomation");
      const submissions = await getAllSubmissionsWithTracking(tenantId, limit);
      
      return res.json(submissions);
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : "Erro ao buscar submissions";
      // Retornar array vazio se erro for de URL inválida
      if (errorMessage.includes('Invalid supabaseUrl')) {
        console.warn('⚠️  URL do Supabase inválida - retornando array vazio');
        return res.status(200).json([]);
      }
      
      console.error("Erro ao buscar submissions:", error);
      return res.status(500).json({
        error: errorMessage,
      });
    }
  });

  app.get("/api/forms/submissions/:id/compliance", async (req: Request, res: Response) => {
    try {
      const { id } = req.params;
      const tenantId = (req.query.tenantId as string) || DEMO_TENANT_ID;

      const { isClienteSupabaseConfigured } = await import("./lib/clienteSupabase");
      if (!isClienteSupabaseConfigured()) {
        return res.status(503).json({
          error: "Supabase do cliente não configurado. Configure REACT_APP_SUPABASE_URL e REACT_APP_SUPABASE_ANON_KEY.",
        });
      }

      const { getSubmissionTrackingStatus } = await import("./lib/formsAutomation");
      const tracking = await getSubmissionTrackingStatus(id, tenantId);
      
      if (!tracking) {
        return res.status(404).json({ error: "Tracking não encontrado para esta submission" });
      }
      
      return res.json(tracking);
    } catch (error) {
      console.error("Erro ao buscar compliance da submission:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao buscar compliance",
      });
    }
  });

  // ============================================
  // AUTOMAÇÃO - Webhook e Controle
  // ============================================

  // Webhook para receber notificações do Supabase quando submission é aprovada
  app.post("/api/webhook/forms-approved", async (req: Request, res: Response) => {
    try {
      const { type, table, record, old_record } = req.body;

      console.log('📩 Webhook recebido:', { type, table, recordId: record?.id });

      // Validar que é uma atualização da tabela form_submissions
      if (table !== 'form_submissions') {
        return res.status(400).json({ error: "Webhook inválido - tabela incorreta" });
      }

      // Verificar se passou de false para true (ou se é INSERT com passed=true)
      const wasApproved = type === 'UPDATE' && old_record?.passed === false && record?.passed === true;
      const isNewApproved = type === 'INSERT' && record?.passed === true;

      if (!wasApproved && !isNewApproved) {
        console.log('ℹ️  Webhook ignorado - submission não foi aprovada nesta atualização');
        return res.json({ status: 'ignored', reason: 'not_approved' });
      }

      console.log('✅ Submission aprovada detectada! Processando automaticamente...');
      console.log(`   Submission ID: ${record.id}`);
      console.log(`   Nome: ${record.contact_name}`);
      console.log(`   Email: ${record.contact_email}`);

      // Processar em background (não bloquear resposta do webhook)
      const { processApprovedSubmission } = await import("./lib/formsAutomation");
      
      // Usar tenant e user padrão (pode ser configurado posteriormente)
      const tenantId = DEMO_TENANT_ID;
      const userId = "00000000-0000-0000-0000-000000000099";

      // Processar assincronamente
      processApprovedSubmission(record.id, tenantId, userId)
        .then(result => {
          if (result.success) {
            console.log(`✅ [WEBHOOK] Submission ${record.id} processada com sucesso`);
          } else {
            console.log(`❌ [WEBHOOK] Falha ao processar submission ${record.id}: ${result.errorMessage}`);
          }
        })
        .catch(error => {
          console.error(`❌ [WEBHOOK] Exceção ao processar submission ${record.id}:`, error);
        });

      // Responder imediatamente para o Supabase (não esperar processamento)
      return res.json({ 
        status: 'accepted', 
        message: 'Submission será processada em background',
        submissionId: record.id,
      });

    } catch (error) {
      console.error("Erro ao processar webhook:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao processar webhook",
      });
    }
  });

  // Status da automação
  app.get("/api/automation/status", async (_req: Request, res: Response) => {
    try {
      const { getAutomationStatus } = await import("./lib/formsAutomationWorker");
      const status = getAutomationStatus();
      return res.json(status);
    } catch (error) {
      console.error("Erro ao buscar status da automação:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao buscar status",
      });
    }
  });

  // Configurar automação
  app.post("/api/automation/config", async (req: Request, res: Response) => {
    try {
      const { enabled, pollingIntervalMinutes, tenantId, userId, limit } = req.body;

      const { updateAutomationConfig, getAutomationConfig } = await import("./lib/formsAutomationWorker");
      
      updateAutomationConfig({
        enabled,
        pollingIntervalMinutes,
        tenantId,
        userId,
        limit,
      });

      const newConfig = getAutomationConfig();
      
      return res.json({ 
        success: true, 
        message: 'Configuração atualizada',
        config: newConfig,
      });
    } catch (error) {
      console.error("Erro ao atualizar configuração:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao atualizar configuração",
      });
    }
  });

  // Trigger manual do job de automação
  app.post("/api/automation/run-now", async (_req: Request, res: Response) => {
    try {
      const { getAutomationConfig } = await import("./lib/formsAutomationWorker");
      const { processAllPendingSubmissions } = await import("./lib/formsAutomation");
      
      const config = getAutomationConfig();
      
      console.log('🔄 Trigger manual do job de automação');
      const result = await processAllPendingSubmissions(
        config.tenantId,
        config.userId,
        config.limit
      );

      return res.json({
        success: true,
        message: 'Job executado manualmente',
        result,
      });
    } catch (error) {
      console.error("Erro ao executar job manual:", error);
      return res.status(500).json({
        error: error instanceof Error ? error.message : "Erro ao executar job",
      });
    }
  });

  app.get("/api/health", (_req: Request, res: Response) => {
    res.json({
      status: "ok",
      bigdatacorpConfigured: isBigdatacorpConfigured(),
      timestamp: new Date().toISOString(),
    });
  });

  const httpServer = createServer(app);

  return httpServer;
}
