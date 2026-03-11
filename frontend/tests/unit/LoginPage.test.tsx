import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { LoginPage } from '@/pages/LoginPage';
import { BrowserRouter } from 'react-router-dom';

const renderWithRouter = (component: React.ReactElement) => {
  return render(<BrowserRouter>{component}</BrowserRouter>);
};

describe('LoginPage', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('应该渲染登录表单', () => {
    renderWithRouter(<LoginPage />);
    
    expect(screen.getByText('媒体存储系统')).toBeInTheDocument();
    expect(screen.getByLabelText('用户名')).toBeInTheDocument();
    expect(screen.getByLabelText('密码')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /登录/i })).toBeInTheDocument();
  });

  it('应该显示验证错误当表单为空时', async () => {
    renderWithRouter(<LoginPage />);
    
    const submitButton = screen.getByRole('button', { name: /登录/i });
    fireEvent.click(submitButton);
    
    // 表单应该有 required 验证
    const usernameInput = screen.getByLabelText('用户名');
    expect(usernameInput).toBeInvalid();
  });

  it('应该调用登录 API 当表单提交时', async () => {
    const { authService } = await import('@/services/auth');
    vi.mocked(authService.login).mockResolvedValue({
      success: true,
      data: {
        token: 'test-token',
        user: { id: 1, username: 'test' },
      },
    });

    renderWithRouter(<LoginPage />);
    
    fireEvent.change(screen.getByLabelText('用户名'), {
      target: { value: 'testuser' },
    });
    fireEvent.change(screen.getByLabelText('密码'), {
      target: { value: 'testpass' },
    });
    
    fireEvent.click(screen.getByRole('button', { name: /登录/i }));
    
    expect(authService.login).toHaveBeenCalledWith({
      username: 'testuser',
      password: 'testpass',
    });
  });
});
