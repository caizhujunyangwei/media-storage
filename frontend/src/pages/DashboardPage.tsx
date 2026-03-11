import { useState } from 'react';
import { FileList } from '@/components/FileList';
import { FilePreview } from '@/components/FilePreview';
import { StorageStatus } from '@/components/StorageStatus';
import type { FileItem } from '@/types';

export function DashboardPage() {
  const [selectedFile, setSelectedFile] = useState<FileItem | null>(null);
  const [refreshKey, setRefreshKey] = useState(0);

  const handleFileSelect = (file: FileItem) => {
    setSelectedFile(file);
  };

  const handleFilesDelete = () => {
    setRefreshKey((prev) => prev + 1);
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold text-gray-900">文件管理</h1>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
        <div className="lg:col-span-3">
          <FileList
            key={refreshKey}
            onFileSelect={handleFileSelect}
            onFilesDelete={handleFilesDelete}
          />
        </div>

        <div className="space-y-6">
          <StorageStatus key={refreshKey} />
          
          <div className="bg-white rounded-xl p-6 shadow-sm border border-gray-200">
            <h3 className="font-semibold text-gray-900 mb-3">📊 快速操作</h3>
            <div className="space-y-2">
              <a
                href="/upload"
                className="block px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors text-center"
              >
                ⬆️ 上传文件
              </a>
            </div>
          </div>
        </div>
      </div>

      {/* 文件预览 */}
      {selectedFile && (
        <FilePreview
          file={selectedFile}
          onClose={() => setSelectedFile(null)}
        />
      )}
    </div>
  );
}
