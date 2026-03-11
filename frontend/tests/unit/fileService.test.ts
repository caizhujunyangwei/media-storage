import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import fileService from '@/services/file';
import request from '@/services/request';

// Mock request
vi.mock('@/services/request', () => ({
  default: {
    get: vi.fn(),
    post: vi.fn(),
    put: vi.fn(),
    delete: vi.fn(),
    getRawInstance: () => ({
      defaults: {
        baseURL: 'http://localhost:8080/api',
      },
      post: vi.fn(),
      get: vi.fn(),
    }),
  },
}));

describe('fileService', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  describe('getFileList', () => {
    it('应该获取文件列表', async () => {
      const mockResponse = {
        success: true,
        data: {
          files: [
            {
              id: 1,
              filename: 'test.txt',
              file_type: 'document',
              file_size: 1024,
            },
          ],
          total: 1,
          page: 1,
          limit: 20,
        },
      };

      vi.mocked(request.get).mockResolvedValue(mockResponse);

      const result = await fileService.getFileList(1, 20);

      expect(result).toEqual(mockResponse);
      expect(request.get).toHaveBeenCalledWith('/files?page=1&limit=20');
    });

    it('应该支持类型筛选', async () => {
      const mockResponse = { success: true, data: { files: [], total: 0, page: 1, limit: 20 } };
      vi.mocked(request.get).mockResolvedValue(mockResponse);

      await fileService.getFileList(1, 20, 'image');

      expect(request.get).toHaveBeenCalledWith('/files?page=1&limit=20&type=image');
    });

    it('应该支持搜索', async () => {
      const mockResponse = { success: true, data: { files: [], total: 0, page: 1, limit: 20 } };
      vi.mocked(request.get).mockResolvedValue(mockResponse);

      await fileService.getFileList(1, 20, undefined, 'test');

      expect(request.get).toHaveBeenCalledWith('/files?page=1&limit=20&search=test');
    });
  });

  describe('deleteFile', () => {
    it('应该删除文件', async () => {
      const mockResponse = { success: true };
      vi.mocked(request.delete).mockResolvedValue(mockResponse);

      const result = await fileService.deleteFile(1);

      expect(result).toEqual(mockResponse);
      expect(request.delete).toHaveBeenCalledWith('/files/1');
    });
  });

  describe('batchDeleteFiles', () => {
    it('应该批量删除文件', async () => {
      const mockResponse = {
        success: true,
        data: { deleted: 3, failed: 0 },
      };
      vi.mocked(request.post).mockResolvedValue(mockResponse);

      const result = await fileService.batchDeleteFiles([1, 2, 3]);

      expect(result).toEqual(mockResponse);
      expect(request.post).toHaveBeenCalledWith('/files/batch-delete', { ids: [1, 2, 3] });
    });
  });

  describe('getStorageStatus', () => {
    it('应该获取存储状态', async () => {
      const mockResponse = {
        success: true,
        data: {
          total_space_gb: 1000,
          used_space_gb: 450,
          available_space_gb: 550,
          usage_percent: 45.0,
          file_count: 1234,
          storage_path: '/data/media-storage',
        },
      };
      vi.mocked(request.get).mockResolvedValue(mockResponse);

      const result = await fileService.getStorageStatus();

      expect(result).toEqual(mockResponse);
      expect(request.get).toHaveBeenCalledWith('/storage/status');
    });
  });
});
