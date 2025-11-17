# ✅ Checklist Rápido: Implementar Dashboard por Cliente

## 🎯 Objetivo
Substituir valores hardcoded demo por sistema real de autenticação multi-tenant.

---

## 📝 RESUMO DO PROBLEMA ATUAL

**Status Atual:**
- ❌ Frontend usa `tenantId` e `userId` hardcoded (valores demo)
- ❌ Sem sistema de login/autenticação
- ✅ Backend já validará tenant/user quando Supabase Master estiver ativo
- ✅ Cache global funcionando
- ✅ Isolamento RLS configurado

**O que precisa ser feito:**
1. Implementar autenticação real
2. Substituir valores hardcoded
3. Criar tenants para cada cliente
4. Configurar dashboards separados

---

## 🔧 MUDANÇAS NECESSÁRIAS POR ARQUIVO

### 1. Frontend: `client/src/pages/dashboard.tsx`

**ANTES (atual - hardcoded):**
```typescript
body: JSON.stringify({ 
  cpf,
  tenantId: "00000000-0000-0000-0000-000000000001", // ❌ Hardcoded
  userId: "demo-admin-user", // ❌ Hardcoded
})
```

**DEPOIS (com autenticação):**
```typescript
// Pegar do contexto de autenticação
const { user, tenant } = useAuth();

body: JSON.stringify({ 
  cpf,
  tenantId: tenant.id, // ✅ Dinâmico
  userId: user.id, // ✅ Dinâmico
})
```

### 2. Backend: `server/routes.ts`

**Já está preparado!** O backend valida automaticamente quando Supabase Master está ativo.

Código atual (linha 60-79):
```typescript
if (isSupabaseMasterConfigured()) {
  if (!tenantId || !userId) {
    return res.status(400).json({
      error: "TenantId e userId são obrigatórios quando usando Supabase Master."
    });
  }
}
```

### 3. Componente de Histórico: `client/src/pages/history.tsx`

**Precisa usar tenantId dinâmico:**
```typescript
const { tenant } = useAuth();

// Nas chamadas de API
const response = await fetch(`/api/compliance/history?tenantId=${tenant.id}`);
```

---

## 🏗️ PASSO A PASSO: IMPLEMENTAR AUTENTICAÇÃO

### Opção 1: Supabase Auth (Mais Fácil)

#### 1.1 Instalar dependência
```bash
npm install @supabase/auth-helpers-react
```

#### 1.2 Criar `client/src/lib/supabase.ts`
```typescript
import { createClient } from '@supabase/supabase-js';

export const supabase = createClient(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_ANON_KEY
);
```

#### 1.3 Criar `client/src/contexts/AuthContext.tsx`
```typescript
import { createContext, useContext, useState, useEffect } from 'react';
import { supabase } from '@/lib/supabase';

interface User {
  id: string;
  email: string;
  tenantId: string;
}

interface AuthContextType {
  user: User | null;
  tenant: { id: string; name: string } | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [tenant, setTenant] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Verificar sessão ao carregar
    supabase.auth.getSession().then(({ data: { session } }) => {
      if (session?.user) {
        // Buscar dados do tenant do usuário
        fetchUserAndTenant(session.user.id);
      }
      setLoading(false);
    });

    // Listener para mudanças de autenticação
    const { data: { subscription } } = supabase.auth.onAuthStateChange(
      (_event, session) => {
        if (session?.user) {
          fetchUserAndTenant(session.user.id);
        } else {
          setUser(null);
          setTenant(null);
        }
      }
    );

    return () => subscription.unsubscribe();
  }, []);

  async function fetchUserAndTenant(userId: string) {
    // Buscar dados do usuário e tenant da tabela users
    const { data } = await supabase
      .from('users')
      .select('*, tenants_registry(*)')
      .eq('id', userId)
      .single();

    if (data) {
      setUser({
        id: data.id,
        email: data.email,
        tenantId: data.tenant_id,
      });
      setTenant(data.tenants_registry);
    }
  }

  const signIn = async (email: string, password: string) => {
    const { error } = await supabase.auth.signInWithPassword({
      email,
      password,
    });
    if (error) throw error;
  };

  const signOut = async () => {
    await supabase.auth.signOut();
    setUser(null);
    setTenant(null);
  };

  return (
    <AuthContext.Provider value={{ user, tenant, loading, signIn, signOut }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) throw new Error('useAuth must be used within AuthProvider');
  return context;
}
```

#### 1.4 Envolver app com AuthProvider: `client/src/App.tsx`
```typescript
import { AuthProvider } from '@/contexts/AuthContext';

function App() {
  return (
    <AuthProvider>
      {/* resto do app */}
    </AuthProvider>
  );
}
```

#### 1.5 Criar página de login: `client/src/pages/login.tsx`
```typescript
import { useState } from 'react';
import { useAuth } from '@/contexts/AuthContext';
import { useLocation } from 'wouter';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const { signIn } = useAuth();
  const [, setLocation] = useLocation();

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    
    try {
      await signIn(email, password);
      setLocation('/');
    } catch (err) {
      setError('Email ou senha inválidos');
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-background">
      <Card className="w-full max-w-md">
        <CardHeader>
          <CardTitle>Login - Nexus Compliance</CardTitle>
        </CardHeader>
        <CardContent>
          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <Input
                type="email"
                placeholder="Email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
              />
            </div>
            <div>
              <Input
                type="password"
                placeholder="Senha"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
              />
            </div>
            {error && <p className="text-sm text-destructive">{error}</p>}
            <Button type="submit" className="w-full">
              Entrar
            </Button>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}
```

#### 1.6 Proteger rotas: Criar `client/src/components/ProtectedRoute.tsx`
```typescript
import { useAuth } from '@/contexts/AuthContext';
import { useLocation } from 'wouter';
import { useEffect } from 'react';

export function ProtectedRoute({ children }: { children: React.ReactNode }) {
  const { user, loading } = useAuth();
  const [, setLocation] = useLocation();

  useEffect(() => {
    if (!loading && !user) {
      setLocation('/login');
    }
  }, [user, loading, setLocation]);

  if (loading) {
    return <div>Carregando...</div>;
  }

  if (!user) {
    return null;
  }

  return <>{children}</>;
}
```

---

### Opção 2: JWT + Backend Próprio

#### 2.1 Criar tabela de usuários
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  tenant_id UUID REFERENCES tenants_registry(id),
  name VARCHAR(255),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_tenant ON users(tenant_id);
```

#### 2.2 Instalar dependências
```bash
npm install jsonwebtoken bcrypt
npm install -D @types/jsonwebtoken @types/bcrypt
```

#### 2.3 Criar rotas de autenticação: `server/auth.ts`
```typescript
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import { db } from './db';
import { users } from '@shared/schema'; // Criar schema

const JWT_SECRET = process.env.JWT_SECRET || 'change-in-production';

export async function login(email: string, password: string) {
  // Buscar usuário
  const user = await db.query.users.findFirst({
    where: eq(users.email, email),
  });

  if (!user) {
    throw new Error('Email ou senha inválidos');
  }

  // Verificar senha
  const isValid = await bcrypt.compare(password, user.password_hash);
  if (!isValid) {
    throw new Error('Email ou senha inválidos');
  }

  // Gerar token
  const token = jwt.sign(
    { 
      userId: user.id,
      tenantId: user.tenant_id,
      email: user.email,
    },
    JWT_SECRET,
    { expiresIn: '7d' }
  );

  return { token, user };
}

export function verifyToken(token: string) {
  return jwt.verify(token, JWT_SECRET);
}
```

#### 2.4 Middleware de autenticação: `server/middleware.ts`
```typescript
import { Request, Response, NextFunction } from 'express';
import { verifyToken } from './auth';

declare global {
  namespace Express {
    interface Request {
      userId?: string;
      tenantId?: string;
    }
  }
}

export function authMiddleware(req: Request, res: Response, next: NextFunction) {
  const token = req.headers.authorization?.replace('Bearer ', '');
  
  if (!token) {
    return res.status(401).json({ error: 'Token não fornecido' });
  }

  try {
    const decoded = verifyToken(token) as any;
    req.userId = decoded.userId;
    req.tenantId = decoded.tenantId;
    next();
  } catch (error) {
    return res.status(401).json({ error: 'Token inválido' });
  }
}
```

#### 2.5 Aplicar middleware nas rotas
```typescript
// server/routes.ts
import { authMiddleware } from './middleware';

// Aplicar em rotas protegidas
app.post("/api/compliance/check", authMiddleware, async (req, res) => {
  const tenantId = req.tenantId; // Vem do token
  const userId = req.userId; // Vem do token
  
  // Resto do código...
});
```

---

## 🗄️ BANCO DE DADOS: CRIAR TENANTS

### SQL para criar novos clientes

```sql
-- 1. Criar tenant
INSERT INTO tenants_registry (id, slug, company_name, is_active)
VALUES (
  '11111111-1111-1111-1111-111111111111', -- UUID único
  'empresa-xyz', -- Slug único
  'Empresa XYZ Ltda', -- Nome da empresa
  true
)
RETURNING *;

-- 2. Criar usuário admin para o tenant (se usar JWT)
INSERT INTO users (email, password_hash, tenant_id, name)
VALUES (
  'admin@empresa-xyz.com',
  '$2b$10$...', -- Hash da senha (usar bcrypt)
  '11111111-1111-1111-1111-111111111111', -- ID do tenant
  'Administrador XYZ'
);
```

### Gerar password hash
```bash
node -e "const bcrypt = require('bcrypt'); bcrypt.hash('senha123', 10, (err, hash) => console.log(hash));"
```

---

## 🌐 DASHBOARDS SEPARADOS POR CLIENTE

### Opção 1: Subdomínios

**URLs:**
- `cliente-a.seusite.com` → TenantId do Cliente A
- `cliente-b.seusite.com` → TenantId do Cliente B

**Implementação:**
```typescript
// client/src/lib/getTenantFromDomain.ts
export function getTenantIdFromDomain(): string | null {
  const hostname = window.location.hostname;
  const subdomain = hostname.split('.')[0];
  
  // Mapear subdomain para tenantId
  const tenantMap: Record<string, string> = {
    'cliente-a': '11111111-1111-1111-1111-111111111111',
    'cliente-b': '22222222-2222-2222-2222-222222222222',
  };
  
  return tenantMap[subdomain] || null;
}
```

### Opção 2: Paths

**URLs:**
- `seusite.com/cliente-a` → TenantId do Cliente A
- `seusite.com/cliente-b` → TenantId do Cliente B

**Implementação:**
```typescript
// No roteamento
const path = window.location.pathname;
const tenantSlug = path.split('/')[1]; // 'cliente-a'

// Buscar tenant do backend
const response = await fetch(`/api/tenants/${tenantSlug}`);
const tenant = await response.json();
```

### Opção 3: Multi-Tenant SaaS (Recomendado)

**Uma URL, múltiplos clientes via autenticação:**
- Usuário faz login
- Sistema identifica tenant do usuário
- Dashboard mostra dados apenas daquele tenant

---

## 📋 CHECKLIST FINAL

### Backend
- [ ] Supabase Master configurado (`SUPABASE_MASTER_URL` e `SERVICE_ROLE_KEY`)
- [ ] Tabela `users` criada (se usar JWT)
- [ ] Rotas de autenticação criadas (`/api/auth/login`, `/api/auth/logout`)
- [ ] Middleware de autenticação implementado
- [ ] Rotas protegidas com middleware

### Frontend
- [ ] AuthContext criado
- [ ] Página de login criada
- [ ] ProtectedRoute component criado
- [ ] Valores hardcoded removidos de `dashboard.tsx`
- [ ] useAuth() usado em todos os componentes
- [ ] Logout button no sidebar

### Database
- [ ] Tenants criados para cada cliente
- [ ] Usuários criados e vinculados aos tenants
- [ ] RLS habilitado no Supabase
- [ ] Políticas RLS testadas

### Testes
- [ ] Login funcional
- [ ] Logout funcional
- [ ] Consulta CPF com tenantId correto
- [ ] Histórico mostra apenas dados do tenant
- [ ] Usuário de um tenant não vê dados de outro
- [ ] Cache global funcionando entre tenants

---

## 🚨 AVISOS IMPORTANTES

### Segurança

1. **NUNCA commitar secrets no Git**
   - Use `.env` para desenvolvimento
   - Use secrets manager em produção

2. **Validar entrada do usuário**
   - Sempre validar tenantId no backend
   - Não confiar no frontend

3. **RLS no Supabase**
   - Executar SQL de correção RLS
   - Arquivo: `CORRIGIR_RLS_FINAL_CORRETO.sql`

### Performance

1. **Cache de autenticação**
   - Usar localStorage para token
   - Refresh token antes de expirar

2. **Índices no banco**
   - Já configurados no schema
   - Verificar com `EXPLAIN ANALYZE`

---

## 📞 REFERÊNCIAS

- **Guia Completo:** `GUIA_EXPORTACAO_PLATAFORMA.md`
- **Setup Supabase:** `GUIA_CONFIGURACAO_SUPABASE.md`
- **Arquitetura:** `replit.md`
- **SQL Setup:** `docs/supabase-master-setup.sql`

---

**Tempo estimado de implementação:** 4-8 horas (dependendo da opção escolhida)

**Prioridade:** 🔴 Alta (necessário para produção)
