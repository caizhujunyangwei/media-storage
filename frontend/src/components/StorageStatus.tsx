import { useEffect, useState } from 'react';
import { fileService } from '@/services/file';
import { useLoading } from '@/hooks/useLoading';
import type { StorageStatus } from '@/types';

export function StorageStatus() {
  const [status, setStatus] = useState<StorageStatus | null>(null);
  const { loading, withLoading } = useLoading();

  const loadStatus = async () => {
    const response = await withLoading(() => fileService.getStorageStatus());
    if (response.success && response.data) {
      setStatus(response.data);
    }
  };

  useEffect(() => {
    loadStatus();
  }, []);

  if (loading || !status) {
    return (
      <div className="bg-white rounded-xl p-6 shadow-sm border border-gray-200">
        <div className="animate-pulse space-y-4">
          <div className="h-4 bg-gray-200 rounded w-1/4"></div>
          <div className="h-2 bg-gray-200 rounded"></div>
          <div className="flex justify-between">
            <div className="h-3 bg-gray-200 rounded w-1/3"></div>
            <div className="h-3 bg-gray-200 rounded w-1/4"></div>
          </div>
        </div>
      </div>
    );
  }

  const usagePercent = status.usage_percent;
  const usageColor = usagePercent > 90
    ? 'bg-red-500'
    : usagePercent > 75
    ? 'bg-yellow-500'
    : 'bg-green-500';

  return (
    <div className="bg-white rounded-xl p-6 shadow-sm border border-gray-200">
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-gray-900">存储状态</h2>
        <span className={`px-3 py-1 rounded-full text-sm font-medium ${
          usagePercent > 90
            ? 'bg-red-100 text-red-700'
            : usagePercent > 75
            ? 'bg-yellow-100 text-yellow-700'
            : 'bg-green-100 text-green-700'
        }`}>
          {usagePercent.toFixed(1)}% 已使用
        </span>
      </div>

      {/* 进度条 */}
      <div className="mb-4">
        <div className="w-full bg-gray-200 rounded-full h-4 overflow-hidden">
          <div
            className={`h-full ${usageColor} transition-all duration-500`}
            style={{ width: `${usagePercent}%` }}
          />
        </div>
      </div>

      {/* 详细信息 */}
      <div className="grid grid-cols-3 gap-4">
        <div>
          <p className="text-sm text-gray-500">总容量</p>
          <p className="text-lg font-semibold text-gray-900">
            {status.total_space_gb} GB
          </p>
        </div>
        <div>
          <p className="text-sm text-gray-500">已使用</p>
          <p className="text-lg font-semibold text-gray-900">
            {status.used_space_gb} GB
          </p>
        </div>
        <div>
          <p className="text-sm text-gray-500">可用空间</p>
          <p className="text-lg font-semibold text-green-600">
            {status.available_space_gb} GB
          </p>
        </div>
      </div>

      {/* 文件统计 */}
      <div className="mt-4 pt-4 border-t border-gray-200">
        <div className="flex items-center justify-between text-sm">
          <span className="text-gray-500">文件总数</span>
          <span className="font-medium text-gray-900">{status.file_count} 个</span>
        </div>
        <div className="flex items-center justify-between text-sm mt-2">
          <span className="text-gray-500">存储路径</span>
          <span className="font-medium text-gray-900 truncate max-w-xs">
            {status.storage_path}
          </span>
        </div>
      </div>
    </div>
  );
}
