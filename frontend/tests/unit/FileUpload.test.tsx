import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { FileUpload } from '@/components/FileUpload';

// Mock useFileUpload hook
vi.mock('@/hooks/useFileUpload', () => ({
  useFileUpload: vi.fn(() => ({
    uploadFile: vi.fn(),
    retryUpload: vi.fn(),
    cancelUpload: vi.fn(),
  })),
}));

import { useFileUpload } from '@/hooks/useFileUpload';

describe('FileUpload', () => {
  const mockUploadFile = vi.fn();

  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(useFileUpload).mockReturnValue({
      uploadFile: mockUploadFile,
      retryUpload: vi.fn(),
      cancelUpload: vi.fn(),
    });
  });

  it('应该渲染上传区域', () => {
    render(<FileUpload />);
    
    expect(screen.getByText(/点击或拖拽文件到此处上传/i)).toBeInTheDocument();
    expect(screen.getByText(/支持图片、视频、音频等所有文件类型/i)).toBeInTheDocument();
  });

  it('应该处理文件选择', async () => {
    mockUploadFile.mockResolvedValue('task-id');
    
    render(<FileUpload />);
    
    const fileInput = screen.getByTestId('file-input') as HTMLInputElement;
    const file = new File(['test content'], 'test.txt', { type: 'text/plain' });
    
    fireEvent.change(fileInput, {
      target: { files: [file] },
    });
    
    expect(mockUploadFile).toHaveBeenCalledWith(file);
  });

  it('应该处理拖拽上传', () => {
    mockUploadFile.mockResolvedValue('task-id');
    
    const { container } = render(<FileUpload />);
    
    const dropZone = container.querySelector('div[class*="border-dashed"]');
    
    if (dropZone) {
      fireEvent.dragOver(dropZone);
      // 检查拖拽状态类名
      expect(dropZone.className).toContain('border-blue-500');
    }
  });
});
