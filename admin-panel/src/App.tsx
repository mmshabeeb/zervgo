import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AuthProvider, useAuth } from './auth/AuthProvider';
import type { AdminModule } from './auth/permissions';
import { AppShell } from './components/AppShell';
import { ToastProvider } from './components/ToastProvider';
import { ThemeProvider } from './theme/ThemeProvider';
import { AccountingPage } from './features/accounting/AccountingPage';
import { LoginPage } from './features/auth/LoginPage';
import { CategoriesPage } from './features/categories/CategoriesPage';
import { CustomersPage } from './features/customers/CustomersPage';
import { DashboardPage } from './features/dashboard/DashboardPage';
import { LocationsPage } from './features/locations/LocationsPage';
import { OrderDetailPage } from './features/orders/OrderDetailPage';
import { OrdersPage } from './features/orders/OrdersPage';
import { ProfilePage } from './features/profile/ProfilePage';
import { PromosPage } from './features/promos/PromosPage';
import { ReviewsPage } from './features/reviews/ReviewsPage';
import { SupportPage } from './features/support/SupportPage';
import { TeamPage } from './features/team/TeamPage';
import { WorkersPage } from './features/workers/WorkersPage';
import { WorkerVerificationPage } from './features/workers/WorkerVerificationPage';

const queryClient = new QueryClient();

function RequireAuth({ children }: { children: React.ReactNode }) {
  const { user } = useAuth();
  if (!user) return <Navigate to="/login" replace />;
  return <>{children}</>;
}

function RequireModule({ module, children }: { module: AdminModule; children: React.ReactNode }) {
  const { can } = useAuth();
  if (!can(module)) {
    return (
      <div className="zg-card p-8 text-center space-y-2" role="alert">
        <h1 className="text-[20px] font-extrabold">403 · Access Restricted</h1>
        <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
          Your current role does not have permission to view this module.
        </p>
      </div>
    );
  }
  return <>{children}</>;
}

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route
        element={
          <RequireAuth>
            <AppShell />
          </RequireAuth>
        }
      >
        <Route path="/" element={<Navigate to="/dashboard" replace />} />
        <Route path="/dashboard" element={<RequireModule module="dashboard"><DashboardPage /></RequireModule>} />
        <Route path="/orders" element={<RequireModule module="orders"><OrdersPage /></RequireModule>} />
        <Route path="/orders/:id" element={<RequireModule module="orders"><OrderDetailPage /></RequireModule>} />
        <Route path="/workers" element={<RequireModule module="workers"><WorkersPage /></RequireModule>} />
        <Route path="/workers/:id/review" element={<RequireModule module="workers"><WorkerVerificationPage /></RequireModule>} />
        <Route path="/customers" element={<RequireModule module="customers"><CustomersPage /></RequireModule>} />
        <Route path="/categories" element={<RequireModule module="catalogue"><CategoriesPage /></RequireModule>} />
        <Route path="/locations" element={<RequireModule module="catalogue"><LocationsPage /></RequireModule>} />
        <Route path="/promos" element={<RequireModule module="catalogue"><PromosPage /></RequireModule>} />
        <Route path="/accounting" element={<RequireModule module="accounting"><AccountingPage /></RequireModule>} />
        <Route path="/reviews" element={<RequireModule module="trust"><ReviewsPage /></RequireModule>} />
        <Route path="/support" element={<RequireModule module="trust"><SupportPage /></RequireModule>} />
        <Route path="/team" element={<RequireModule module="team"><TeamPage /></RequireModule>} />
        <Route path="/profile" element={<RequireModule module="profile"><ProfilePage /></RequireModule>} />
      </Route>
      <Route path="*" element={<Navigate to="/dashboard" replace />} />
    </Routes>
  );
}

export default function App() {
  return (
    <ThemeProvider>
      <ToastProvider>
        <AuthProvider>
          <QueryClientProvider client={queryClient}>
            <BrowserRouter>
              <AppRoutes />
            </BrowserRouter>
          </QueryClientProvider>
        </AuthProvider>
      </ToastProvider>
    </ThemeProvider>
  );
}
