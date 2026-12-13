import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';
import App from '../App';
import { resetMockStore } from '../api/adminApi';

describe('ZervGo Admin Panel UI', () => {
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
});
