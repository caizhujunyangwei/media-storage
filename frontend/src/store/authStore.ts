import { create } from 'zustand';
import { authService } from '@/services/auth';
import type { User } from '@/types';

interface AuthState {
  user: User | null;
  token: string | null;
  isAuthenticated: boolean;
  login: (token: string, user: User) => void;
  logout: () => void;
  checkAuth: () => boolean;
}

export const useAuthStore = create<AuthState>((set) => ({
  user: authService.getCurrentUser(),
  token: authService.getToken(),
  isAuthenticated: authService.isAuthenticated(),

  login: (token, user) => {
    localStorage.setItem('token', token);
    localStorage.setItem('user', JSON.stringify(user));
    set({ token, user, isAuthenticated: true });
  },

  logout: () => {
    authService.logout();
    set({ token: null, user: null, isAuthenticated: false });
  },

  checkAuth: () => {
    const isAuth = authService.isAuthenticated();
    set({
      token: authService.getToken(),
      user: authService.getCurrentUser(),
      isAuthenticated: isAuth,
    });
    return isAuth;
  },
}));
