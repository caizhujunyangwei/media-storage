import { useCallback } from 'react';
import { useUploadStore } from '@/store/uploadStore';
import { fileService } from '@/services/file';
import type { UploadTask } from '@/types';

const CHUNK_SIZE = parseInt(import.meta.env.VITE_CHUNK_SIZE) || 10 * 1024 * 1024; // 10MB

export function useFileUpload() {
  const { addTask, updateTask, removeTask } = useUploadStore();

  const calculateSpeed = useCallback((uploadedSize: number, startTime: number): number => {
    const elapsed = (Date.now() - startTime) / 1000;
    return elapsed > 0 ? uploadedSize / elapsed : 0;
  }, []);

  const uploadFile = useCallback(async (file: File): Promise<string> => {
    const taskId = `${file.name}-${Date.now()}`;
    const startTime = Date.now();

    // 创建上传任务
    const task: UploadTask = {
      id: taskId,
      file,
      progress: 0,
      status: 'pending',
      speed: 0,
      uploaded_size: 0,
      total_size: file.size,
      retry_count: 0,
    };

    addTask(task);

    try {
      updateTask(taskId, { status: 'uploading' });

      // 判断是否需要分片上传
      if (file.size > CHUNK_SIZE) {
        // 分片上传
        const initResponse = await fileService.initUpload({
          filename: file.name,
          file_size: file.size,
          mime_type: file.type,
          chunk_count: Math.ceil(file.size / CHUNK_SIZE),
        });

        if (!initResponse.success || !initResponse.data) {
          throw new Error(initResponse.message || '初始化上传失败');
        }

        const { upload_id, uploaded_chunks } = initResponse.data;
        updateTask(taskId, { upload_id });

        // 上传分片
        await fileService.uploadByChunks(
          file,
          upload_id,
          uploaded_chunks,
          (progress, uploadedSize) => {
            const speed = calculateSpeed(uploadedSize, startTime);
            updateTask(taskId, {
              progress,
              uploaded_size: uploadedSize,
              speed,
            });
          }
        );
      } else {
        // 普通上传
        await fileService.uploadFile(file, (progress) => {
          const uploadedSize = (progress / 100) * file.size;
          const speed = calculateSpeed(uploadedSize, startTime);
          updateTask(taskId, {
            progress,
            uploaded_size: uploadedSize,
            speed,
          });
        });
      }

      updateTask(taskId, {
        status: 'completed',
        progress: 100,
        uploaded_size: file.size,
      });

      return taskId;
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : '上传失败';
      updateTask(taskId, {
        status: 'failed',
        error: errorMessage,
        retry_count: task.retry_count + 1,
      });
      throw error;
    }
  }, [addTask, updateTask, calculateSpeed]);

  const retryUpload = useCallback(async (taskId: string) => {
    const task = useUploadStore.getState().tasks.get(taskId);
    if (!task) return;

    updateTask(taskId, { error: undefined, status: 'pending' });
    await uploadFile(task.file);
  }, [uploadFile, updateTask]);

  const cancelUpload = useCallback((taskId: string) => {
    // 这里可以添加取消上传的逻辑
    // 目前主要依靠组件卸载来中断
    removeTask(taskId);
  }, [removeTask]);

  return {
    uploadFile,
    retryUpload,
    cancelUpload,
  };
}
