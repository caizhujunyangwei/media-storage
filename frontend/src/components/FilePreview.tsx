import { useState } from 'react';
import type { FileItem } from '@/types';
import { formatFileSize, formatDuration } from '@/utils';

interface FilePreviewProps {
  file: FileItem;
  onClose: () => void;
}

export function FilePreview({ file, onClose }: FilePreviewProps) {
  const [loading, setLoading] = useState(true);

  const handleLoad = () => {
    setLoading(false);
  };

  const renderPreview = () => {
    const previewUrl = `/api/files/${file.id}/preview`;

    switch (file.file_type) {
      case 'image':
        return (
          <div className="relative w-full h-full flex items-center justify-center bg-black">
            {loading && (
              <div className="absolute inset-0 flex items-center justify-center">
                <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-white"></div>
              </div>
            )}
            <img
              src={previewUrl}
              alt={file.filename}
              className="max-w-full max-h-full object-contain"
              onLoad={handleLoad}
            />
          </div>
        );

      case 'video':
        return (
          <div className="relative w-full h-full flex items-center justify-center bg-black">
            <video
              src={previewUrl}
              className="max-w-full max-h-full"
              controls
              autoPlay
              onLoadedData={handleLoad}
            >
              您的浏览器不支持视频播放
            </video>
          </div>
        );

      case 'audio':
        return (
          <div className="w-full h-full flex items-center justify-center bg-gray-100">
            <div className="w-full max-w-md p-6 bg-white rounded-xl shadow-lg">
              <div className="text-center mb-4">
                <div className="text-4xl mb-2">🎵</div>
                <h3 className="font-medium text-gray-900 truncate">{file.filename}</h3>
                <p className="text-sm text-gray-500">{formatFileSize(file.file_size)}</p>
              </div>
              <audio
                src={previewUrl}
                controls
                className="w-full"
                onLoadedData={handleLoad}
              >
                您的浏览器不支持音频播放
              </audio>
            </div>
          </div>
        );

      default:
        return (
          <div className="w-full h-full flex items-center justify-center bg-gray-100">
            <div className="text-center">
              <div className="text-6xl mb-4">📄</div>
              <h3 className="font-medium text-gray-900 mb-2">{file.filename}</h3>
              <p className="text-sm text-gray-500 mb-4">
                {formatFileSize(file.file_size)}
              </p>
              <a
                href={`/api/files/${file.id}/download`}
                className="inline-block px-6 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors"
              >
                下载文件
              </a>
            </div>
          </div>
        );
    }
  };

  return (
    <div className="fixed inset-0 bg-black bg-opacity-90 z-50 flex items-center justify-center">
      <div className="relative w-full h-full max-w-7xl max-h-[90vh] m-4">
        {/* 关闭按钮 */}
        <button
          onClick={onClose}
          className="absolute top-4 right-4 z-10 w-10 h-10 bg-white bg-opacity-20 hover:bg-opacity-30 rounded-full flex items-center justify-center text-white transition-all"
        >
          <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
          </svg>
        </button>

        {/* 文件信息 */}
        <div className="absolute bottom-4 left-4 right-4 z-10 bg-black bg-opacity-70 rounded-lg p-4 text-white">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="font-medium truncate max-w-2xl">{file.filename}</h3>
              <p className="text-sm text-gray-300">
                {formatFileSize(file.file_size)}
                {file.duration && (
                  <span className="ml-2">• {formatDuration(file.duration)}</span>
                )}
                {file.width && file.height && (
                  <span className="ml-2">• {file.width}x{file.height}</span>
                )}
              </p>
            </div>
            <a
              href={`/api/files/${file.id}/download`}
              className="px-4 py-2 bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors"
            >
              下载
            </a>
          </div>
        </div>

        {/* 预览内容 */}
        <div className="w-full h-full">
          {renderPreview()}
        </div>
      </div>
    </div>
  );
}
