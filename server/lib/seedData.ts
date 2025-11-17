import { db } from "../db";
import { tenantsRegistry, users } from "@shared/schema";
import { eq } from "drizzle-orm";
import { getSupabaseMaster, isSupabaseMasterConfigured } from "./supabaseMaster";

export const DEMO_TENANT_ID = "00000000-0000-0000-0000-000000000001";
export const DEMO_USER_ID = "00000000-0000-0000-0000-000000000099";
export const DEMO_USER_EMAIL = "admin@demo.com";
export const DEMO_USER_PASSWORD = "demo123456";

async function seedTenantInSupabaseMaster() {
  try {
    const supabase = getSupabaseMaster();
    
    const { data: existing, error: selectError } = await supabase
      .from('tenants_registry')
      .select('*')
      .eq('id', DEMO_TENANT_ID)
      .single();

    if (existing) {
      console.log("✓ Demo tenant already exists in Supabase MESTRE");
      return existing;
    }

    const { data, error } = await supabase
      .from('tenants_registry')
      .insert({
        id: DEMO_TENANT_ID,
        slug: 'demo-tenant',
        company_name: 'Demo Company (Desenvolvimento)',
        is_active: true,
      })
      .select()
      .single();

    if (error) {
      if (error.code === '42501') {
        console.log("⚠️  RLS bloqueando criação de tenant. Execute o SQL de correção RLS no Supabase primeiro.");
        console.log("⚠️  Arquivo: CORRIGIR_RLS_FINAL_CORRETO.sql");
      } else {
        console.error("Erro ao criar tenant no Supabase MESTRE:", error);
      }
      return null;
    }

    console.log("✓ Demo tenant criado no Supabase MESTRE");
    return data;
  } catch (error) {
    console.error("Exceção ao criar tenant no Supabase MESTRE:", error);
    return null;
  }
}

async function seedDemoUserInSupabaseMaster() {
  try {
    const supabase = getSupabaseMaster();
    
    const { data: existingUser } = await supabase
      .from('users')
      .select('*')
      .eq('email', DEMO_USER_EMAIL)
      .single();

    if (existingUser) {
      console.log("✓ Demo user already exists in database");
      return existingUser;
    }

    const { data: authUser, error: createAuthError } = await supabase.auth.admin.createUser({
      email: DEMO_USER_EMAIL,
      password: DEMO_USER_PASSWORD,
      email_confirm: true,
    });

    if (createAuthError) {
      if (createAuthError.message.includes('already registered')) {
        console.log("✓ Demo user already exists in Supabase Auth");
        
        const { data: existingAuthUsers } = await supabase.auth.admin.listUsers();
        const existingAuthUser = existingAuthUsers?.users.find(u => u.email === DEMO_USER_EMAIL);
        
        if (existingAuthUser) {
          const { data: userData, error: userInsertError } = await supabase
            .from('users')
            .insert({
              id: existingAuthUser.id,
              email: DEMO_USER_EMAIL,
              tenant_id: DEMO_TENANT_ID,
              name: 'Demo Admin User',
            })
            .select()
            .single();

          if (userInsertError && userInsertError.code !== '23505') {
            console.error("Erro ao criar registro de usuário na tabela users:", userInsertError);
            return null;
          }

          console.log("✓ Demo user record created in users table");
          return userData;
        }
      } else {
        console.error("Erro ao criar usuário no Supabase Auth:", createAuthError);
        return null;
      }
    }

    if (authUser?.user) {
      const { data: userData, error: userInsertError } = await supabase
        .from('users')
        .insert({
          id: authUser.user.id,
          email: DEMO_USER_EMAIL,
          tenant_id: DEMO_TENANT_ID,
          name: 'Demo Admin User',
        })
        .select()
        .single();

      if (userInsertError) {
        console.error("Erro ao criar registro de usuário na tabela users:", userInsertError);
        return null;
      }

      console.log("✓ Demo user created successfully in Supabase Auth and users table");
      return userData;
    }

    return null;
  } catch (error) {
    console.error("Exceção ao criar demo user:", error);
    return null;
  }
}

export async function seedDemoTenant() {
  try {
    // Registrar no Supabase Master se configurado
    if (isSupabaseMasterConfigured()) {
      console.log("🔗 Conectando ao Supabase MESTRE...");
      await seedTenantInSupabaseMaster();
      await seedDemoUserInSupabaseMaster();
    }

    // Também registrar no banco local (para desenvolvimento)
    const existing = await db
      .select()
      .from(tenantsRegistry)
      .where(eq(tenantsRegistry.id, DEMO_TENANT_ID))
      .limit(1);

    if (existing.length > 0) {
      console.log("✓ Demo tenant already exists");
      return existing[0];
    }

    const result = await db
      .insert(tenantsRegistry)
      .values({
        id: DEMO_TENANT_ID,
        slug: "demo",
        companyName: "Demo Corporation",
        isActive: true,
      })
      .returning();

    console.log("✓ Demo tenant created successfully");
    return result[0];
  } catch (error) {
    console.error("Error seeding demo tenant:", error);
    throw error;
  }
}
