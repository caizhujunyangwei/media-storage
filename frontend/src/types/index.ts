// API 响应类型
export interface ApiResponse<T = any> {
  success: boolean;
  data?: T;
  message?: string;
}

// 用户相关
export interface User {
  id: number;
  username: string;
}

export interface LoginRequest {
  username: string;
  password: string;
}

export interface LoginResponse {
  token: string;
  user: User;
}

// 文件相关
export type FileType = 'image' | 'video' | 'audio' | 'document' | 'other';
export type UploadStatus = 'pending' | 'uploading' | 'completed' | 'failed' | 'merged';

export interface FileItem {
  id: number;
  filename: string;
  stored_name: string;
  file_path: string;
  file_type: FileType;
  file_size: number;
  mime_type: string;
  duration?: number;
  width?: number;
  height?: number;
  preview_url: string;
  download_url: string;
  created_at: string;
}

export interface FileListResponse {
  files: FileItem[];
  total: number;
  page: number;
  limit: number;
}

// 上传相关
export interface UploadInitRequest {
  filename: string;
  file_size: number;
  mime_type: string;
  chunk_count: number;
}

export interface UploadInitResponse {
  upload_id: string;
  chunk_size: number;
  uploaded_chunks: number[];
}

export interface UploadChunkResponse {
  upload_id: string;
  chunk_index: number;
  chunk_size: number;
  uploaded_count: number;
  total_count: number;
}

export interface UploadMergeRequest {
  upload_id: string;
}

export interface UploadStatusResponse {
  upload_id: string;
  filename: string;
  total_chunks: number;
  uploaded_chunks: number;
  uploaded_size: number;
  total_size: number;
  progress_percent: number;
  status: UploadStatus;
}

// 存储状态
export interface StorageStatus {
  total_space_gb: number;
  used_space_gb: number;
  available_space_gb: number;
  usage_percent: number;
  file_count: number;
  storage_path: string;
}

// 批量删除
export interface BatchDeleteRequest {
  ids: number[];
}

export interface BatchDeleteResponse {
  deleted: number;
  failed: number;
}

// 上传任务
export interface UploadTask {
  id: string;
  file: File;
  upload_id?: string;
  progress: number;
  status: UploadStatus;
  speed: number;
  uploaded_size: number;
  total_size: number;
  retry_count: number;
  error?: string;
}
