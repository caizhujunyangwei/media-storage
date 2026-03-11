import { useState } from 'react';
import { FileUpload } from '@/components/FileUpload';
import { StorageStatus } from '@/components/StorageStatus';

export function UploadPage() {
  const [refreshKey, setRefreshKey] = useState(0);

  const handleUploadComplete = () => {
    setRefreshKey((prev) => prev + 1);
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold text-gray-900">上传文件</h1>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2">
          <FileUpload onUploadComplete={handleUploadComplete} />
        </div>

        <div className="space-y-6">
          <StorageStatus key={refreshKey} />
          
          <div className="bg-blue-50 border border-blue-200 rounded-xl p-6">
            <h3 className="font-semibold text-blue-900 mb-3">💡 上传提示</h3>
            <ul className="space-y-2 text-sm text-blue-800">
              <li>• 支持拖拽上传，也可点击选择文件</li>
              <li>• 大文件（&gt;10MB）自动分片上传</li>
              <li>• 支持断点续传，网络中断可恢复</li>
              <li>• 单分片大小：10MB</li>
              <li>• 并发上传数：5 个分片</li>
              <li>• 支持超大文件（10GB+）</li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  );
}
