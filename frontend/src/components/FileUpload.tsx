import { useRef, useState, useCallback } from 'react';
import { useFileUpload } from '@/hooks/useFileUpload';
import { useUploadStore } from '@/store/uploadStore';
import { formatFileSize, formatSpeed, cn } from '@/utils';
import type { UploadTask } from '@/types';

interface FileUploadProps {
  onUploadComplete?: () => void;
}

export function FileUpload({ onUploadComplete }: FileUploadProps) {
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [isDragging, setIsDragging] = useState(false);
  const { uploadFile } = useFileUpload();
  const tasks = useUploadStore((state) => Array.from(state.tasks.values()).filter(Boolean));

  const handleFiles = useCallback((files: FileList | null) => {
    if (!files) return;

    Array.from(files).forEach(async (file) => {
      try {
        await uploadFile(file);
        onUploadComplete?.();
      } catch (error) {
        console.error('Upload failed:', error);
      }
    });
  }, [uploadFile, onUploadComplete]);

  const handleDragOver = useCallback((e: React.DragEvent) => {
    e.preventDefault();
    setIsDragging(true);
  }, []);

  const handleDragLeave = useCallback((e: React.DragEvent) => {
    e.preventDefault();
    setIsDragging(false);
  }, []);

  const handleDrop = useCallback((e: React.DragEvent) => {
    e.preventDefault();
    setIsDragging(false);
    handleFiles(e.dataTransfer.files);
  }, [handleFiles]);

  const handleClick = () => {
    fileInputRef.current?.click();
  };

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    handleFiles(e.target.files);
    e.target.value = '';
  };

  return (
    <div className="space-y-4">
      {/* 上传区域 */}
      <div
        className={cn(
          'border-2 border-dashed rounded-xl p-8 text-center cursor-pointer transition-all duration-200',
          isDragging
            ? 'border-blue-500 bg-blue-50'
            : 'border-gray-300 hover:border-blue-400 hover:bg-gray-50'
        )}
        onDragOver={handleDragOver}
        onDragLeave={handleDragLeave}
        onDrop={handleDrop}
        onClick={handleClick}
      >
        <input
          ref={fileInputRef}
          type="file"
          multiple
          className="hidden"
          data-testid="file-input"
          onChange={handleFileChange}
        />
        
        <div className="space-y-4">
          <div className="text-5xl">📁</div>
          <div>
            <p className="text-lg font-medium text-gray-700">
              点击或拖拽文件到此处上传
            </p>
            <p className="text-sm text-gray-500 mt-1">
              支持图片、视频、音频等所有文件类型，支持超大文件分片上传
            </p>
          </div>
          <div className="flex items-center justify-center gap-4 text-sm text-gray-500">
            <span>分片大小：10MB</span>
            <span>•</span>
            <span>并发数：5</span>
            <span>•</span>
            <span>支持断点续传</span>
          </div>
        </div>
      </div>

      {/* 上传任务列表 */}
      {tasks.length > 0 && (
        <div className="space-y-3">
          <h3 className="text-sm font-medium text-gray-700">上传任务</h3>
          {tasks.map((task) => (
            <UploadTaskItem key={task.id} task={task!} />
          ))}
        </div>
      )}
    </div>
  );
}

interface UploadTaskItemProps {
  task: UploadTask;
}

function UploadTaskItem({ task }: UploadTaskItemProps) {
  const { retryUpload } = useFileUpload();

  const getStatusColor = (): string => {
    switch (task.status) {
      case 'completed':
        return 'text-green-600';
      case 'failed':
        return 'text-red-600';
      case 'uploading':
        return 'text-blue-600';
      default:
        return 'text-gray-600';
    }
  };

  const getStatusText = (): string => {
    switch (task.status) {
      case 'completed':
        return '✓ 完成';
      case 'failed':
        return '✗ 失败';
      case 'uploading':
        return '↑ 上传中';
      case 'pending':
        return '○ 等待中';
      case 'merged':
        return '✓ 已合并';
      default:
        return task.status;
    }
  };

  return (
    <div className="bg-white rounded-lg p-4 shadow-sm border border-gray-200">
      <div className="flex items-center justify-between mb-2">
        <div className="flex-1 min-w-0">
          <p className="text-sm font-medium text-gray-900 truncate">
            {task.file.name}
          </p>
          <p className="text-xs text-gray-500">
            {formatFileSize(task.uploaded_size)} / {formatFileSize(task.total_size)}
          </p>
        </div>
        <div className="flex items-center gap-2 ml-4">
          <span className={`text-sm font-medium ${getStatusColor()}`}>
            {getStatusText()}
          </span>
          {task.status === 'failed' && (
            <button
              onClick={() => retryUpload(task.id)}
              className="text-xs text-blue-600 hover:text-blue-700"
            >
              重试
            </button>
          )}
        </div>
      </div>

      <div className="space-y-2">
        <div className="w-full bg-gray-200 rounded-full h-2">
          <div
            className={`h-2 rounded-full transition-all duration-300 ${
              task.status === 'failed' ? 'bg-red-500' : 'bg-blue-500'
            }`}
            style={{ width: `${task.progress}%` }}
          />
        </div>

        <div className="flex items-center justify-between text-xs text-gray-500">
          <span>{task.progress.toFixed(1)}%</span>
          {task.status === 'uploading' && (
            <span>{formatSpeed(task.speed)}</span>
          )}
        </div>
      </div>

      {task.error && (
        <p className="mt-2 text-xs text-red-600">{task.error}</p>
      )}
    </div>
  );
}
