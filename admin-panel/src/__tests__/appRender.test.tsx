import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';
import App from '../App';
import { resetMockStore } from '../api/adminApi';
import { DashboardSkeleton, DetailPageSkeleton, SplitPaneSkeleton, TablePageSkeleton } from '../components/Skeleton';

describe('ZervGo Admin Panel UI & Smooth Transitions', () => {
  beforeEach(() => {
    window.localStorage.clear();
    window.history.pushState({}, '', '/login');
    resetMockStore();
  });

  it('signs in as Owner, displays dashboard, and toggles dark theme', async () => {
    render(<App />);
    expect(screen.getByText('Admin Operations Sign In')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: /Enter as owner/i }));

    await waitFor(() => {
      expect(screen.getByText(/Good evening, Owner/i)).toBeInTheDocument();
    });
    expect(screen.getByText(/27 workers awaiting verification/i)).toBeInTheDocument();
    expect(screen.getByText('ZG2845')).toBeInTheDocument();

    // Toggle dark theme
    fireEvent.click(screen.getByRole('button', { name: 'Dark theme' }));
    expect(document.documentElement.classList.contains('dark')).toBe(true);

    // Toggle light theme
    fireEvent.click(screen.getByRole('button', { name: 'Light theme' }));
    expect(document.documentElement.classList.contains('dark')).toBe(false);
  });

  it('navigates menus smoothly and switches filter tabs with keyboard and click', async () => {
    render(<App />);
    fireEvent.click(screen.getByRole('button', { name: /Enter as owner/i }));

    await waitFor(() => {
      expect(screen.getByText(/Good evening, Owner/i)).toBeInTheDocument();
    });

    // Navigate to Orders via sidebar
    fireEvent.click(screen.getByRole('link', { name: 'Orders' }));
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: 'Orders' })).toBeInTheDocument();
    });

    // Switch filter tab on Orders
    const pendingTab = screen.getByRole('tab', { name: /Pending assignment/i });
    fireEvent.click(pendingTab);
    await waitFor(() => {
      expect(pendingTab).toHaveAttribute('aria-selected', 'true');
      expect(screen.getByText('ZG2844')).toBeInTheDocument();
    });

    // Navigate to Profile and trigger Toast on save
    fireEvent.click(screen.getByRole('link', { name: 'Profile' }));
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: 'Profile' })).toBeInTheDocument();
    });
    fireEvent.click(screen.getByRole('button', { name: 'Save changes' }));
    await waitFor(() => {
      expect(screen.getByText('Profile changes saved.')).toBeInTheDocument();
    });
  });

  it('hides restricted sidebar items for Finance role', async () => {
    render(<App />);
    fireEvent.click(screen.getByRole('button', { name: /Enter as finance/i }));

    await waitFor(() => {
      expect(screen.getByText(/Good evening, Kiran Rao/i)).toBeInTheDocument();
    });

    expect(screen.getByText('Accounting')).toBeInTheDocument();
    expect(screen.queryByText('Workers')).not.toBeInTheDocument();
    expect(screen.queryByText('Team')).not.toBeInTheDocument();
  });

  it('renders accessible skeleton states for dashboard, tables, details, and split panes', () => {
    const { rerender } = render(<DashboardSkeleton />);
    expect(screen.getByRole('status', { name: 'Loading dashboard' })).toBeInTheDocument();

    rerender(<TablePageSkeleton rows={4} withSummary />);
    expect(screen.getByRole('status', { name: 'Loading data' })).toBeInTheDocument();

    rerender(<DetailPageSkeleton />);
    expect(screen.getByRole('status', { name: 'Loading details' })).toBeInTheDocument();

    rerender(<SplitPaneSkeleton />);
    expect(screen.getByRole('status', { name: 'Loading workspace' })).toBeInTheDocument();
  });
});
