import request from './request';
import type { ApiResponse, LoginRequest, LoginResponse, User } from '@/types';

export const authService = {
  // 用户登录
  async login(data: LoginRequest): Promise<ApiResponse<LoginResponse>> {
    return request.post<ApiResponse<LoginResponse>>('/auth/login', data);
  },

  // 用户登出
  logout() {
    localStorage.removeItem('token');
    localStorage.removeItem('user');
  },

  // 获取当前用户
  getCurrentUser(): User | null {
    const userStr = localStorage.getItem('user');
    if (userStr) {
      try {
        return JSON.parse(userStr);
      } catch {
        return null;
      }
    }
    return null;
  },

  // 检查是否已登录
  isAuthenticated(): boolean {
    return !!localStorage.getItem('token');
  },

  // 获取 Token
  getToken(): string | null {
    return localStorage.getItem('token');
  },
};
