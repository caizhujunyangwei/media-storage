import axios from 'axios';
import request from './request';
import type {
  ApiResponse,
  FileItem,
  FileListResponse,
  UploadInitRequest,
  UploadInitResponse,
  UploadChunkResponse,
  UploadMergeRequest,
  UploadStatusResponse,
  StorageStatus,
  BatchDeleteResponse,
} from '@/types';

const CHUNK_SIZE = parseInt(import.meta.env.VITE_CHUNK_SIZE) || 10 * 1024 * 1024; // 10MB
const MAX_CONCURRENT_UPLOADS = parseInt(import.meta.env.VITE_MAX_CONCURRENT_UPLOADS) || 5;

export const fileService = {
  // 获取文件列表
  async getFileList(
    page: number = 1,
    limit: number = 20,
    type?: string,
    search?: string
  ): Promise<ApiResponse<FileListResponse>> {
    const params = new URLSearchParams({
      page: page.toString(),
      limit: limit.toString(),
    });
    if (type && type !== 'all') params.append('type', type);
    if (search) params.append('search', search);

    return request.get<ApiResponse<FileListResponse>>(`/files?${params.toString()}`);
  },

  // 获取文件详情
  async getFileDetail(id: number): Promise<ApiResponse<FileItem>> {
    return request.get<ApiResponse<FileItem>>(`/files/${id}`);
  },

  // 初始化上传
  async initUpload(data: UploadInitRequest): Promise<ApiResponse<UploadInitResponse>> {
    return request.post<ApiResponse<UploadInitResponse>>('/files/upload/init', data);
  },

  // 上传分片
  async uploadChunk(
    uploadId: string,
    chunkIndex: number,
    chunk: Blob,
    onProgress?: (progress: number) => void
  ): Promise<ApiResponse<UploadChunkResponse>> {
    const formData = new FormData();
    formData.append('upload_id', uploadId);
    formData.append('chunk_index', chunkIndex.toString());
    formData.append('chunk', chunk);

    const rawInstance = request.getRawInstance();
    const response = await rawInstance.post('/files/upload/chunk', formData, {
      headers: {
        'Content-Type': 'multipart/form-data',
      },
      onUploadProgress: (progressEvent) => {
        if (onProgress && progressEvent.total) {
          onProgress(progressEvent.loaded / progressEvent.total);
        }
      },
    });

    return response as unknown as ApiResponse<UploadChunkResponse>;
  },

  // 合并分片
  async mergeChunks(data: UploadMergeRequest): Promise<ApiResponse<FileItem>> {
    return request.post<ApiResponse<FileItem>>('/files/upload/merge', data);
  },

  // 查询上传进度
  async getUploadStatus(uploadId: string): Promise<ApiResponse<UploadStatusResponse>> {
    return request.get<ApiResponse<UploadStatusResponse>>(`/files/upload/status?upload_id=${uploadId}`);
  },

  // 普通文件上传（小文件）
  async uploadFile(
    file: File,
    onProgress?: (progress: number) => void
  ): Promise<ApiResponse<FileItem>> {
    const formData = new FormData();
    formData.append('file', file);

    const rawInstance = request.getRawInstance();
    const response = await rawInstance.post('/files/upload', formData, {
      headers: {
        'Content-Type': 'multipart/form-data',
      },
      onUploadProgress: (progressEvent) => {
        if (onProgress && progressEvent.total) {
          onProgress(progressEvent.loaded / progressEvent.total);
        }
      },
    });

    return response as unknown as ApiResponse<FileItem>;
  },

  // 分片上传（大文件）
  async uploadByChunks(
    file: File,
    uploadId: string,
    uploadedChunks: number[] = [],
    onProgress?: (progress: number, uploadedSize: number) => void
  ): Promise<ApiResponse<FileItem>> {
    const totalChunks = Math.ceil(file.size / CHUNK_SIZE);
    const chunksToUpload: number[] = [];

    // 找出需要上传的分片
    for (let i = 0; i < totalChunks; i++) {
      if (!uploadedChunks.includes(i)) {
        chunksToUpload.push(i);
      }
    }

    // 并发上传分片
    const uploadChunkWithRetry = async (chunkIndex: number, retryCount = 0): Promise<void> => {
      const start = chunkIndex * CHUNK_SIZE;
      const end = Math.min(start + CHUNK_SIZE, file.size);
      const chunk = file.slice(start, end);

      try {
        await this.uploadChunk(uploadId, chunkIndex, chunk);
        
        // 更新进度
        const completedChunks = totalChunks - chunksToUpload.length + 1;
        const progress = (completedChunks / totalChunks) * 100;
        const uploadedSize = completedChunks * CHUNK_SIZE;
        onProgress?.(progress, uploadedSize);
      } catch (error) {
        if (retryCount < 3) {
          // 重试
          await uploadChunkWithRetry(chunkIndex, retryCount + 1);
        } else {
          throw error;
        }
      }
    };

    // 并发控制
    const concurrencyLimit = MAX_CONCURRENT_UPLOADS;
    const running = new Set<Promise<void>>();

    for (const chunkIndex of chunksToUpload) {
      const promise = uploadChunkWithRetry(chunkIndex);
      running.add(promise);
      
      promise.then(() => running.delete(promise));
      
      if (running.size >= concurrencyLimit) {
        await Promise.race(running);
      }
    }

    await Promise.all(running);

    // 合并分片
    return this.mergeChunks({ upload_id: uploadId });
  },

  // 预览文件
  getPreviewUrl(id: number): string {
    const token = localStorage.getItem('token');
    return `${request.getRawInstance().defaults.baseURL}/files/${id}/preview?token=${token}`;
  },

  // 下载文件
  async downloadFile(id: number, onProgress?: (progress: number) => void): Promise<Blob> {
    const token = localStorage.getItem('token');
    const response = await axios.get(`/files/${id}/download`, {
      baseURL: request.getRawInstance().defaults.baseURL,
      headers: {
        Authorization: `Bearer ${token}`,
      },
      responseType: 'blob',
      onDownloadProgress: (progressEvent) => {
        if (onProgress && progressEvent.total) {
          onProgress(progressEvent.loaded / progressEvent.total);
        }
      },
    });

    return response.data;
  },

  // 删除文件
  async deleteFile(id: number): Promise<ApiResponse<void>> {
    return request.delete<ApiResponse<void>>(`/files/${id}`);
  },

  // 批量删除文件
  async batchDeleteFiles(ids: number[]): Promise<ApiResponse<BatchDeleteResponse>> {
    return request.post<ApiResponse<BatchDeleteResponse>>('/files/batch-delete', { ids });
  },

  // 获取存储状态
  async getStorageStatus(): Promise<ApiResponse<StorageStatus>> {
    return request.get<ApiResponse<StorageStatus>>('/storage/status');
  },
};

export default fileService;
