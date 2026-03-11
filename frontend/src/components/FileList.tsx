import { useState, useEffect } from 'react';
import { fileService } from '@/services/file';
import { usePagination } from '@/hooks/usePagination';
import { useLoading } from '@/hooks/useLoading';
import type { FileItem, FileType } from '@/types';
import { formatFileSize, formatDate, getFileIcon } from '@/utils';

interface FileListProps {
  onFileSelect?: (file: FileItem) => void;
  onFilesDelete?: (ids: number[]) => void;
}

export function FileList({ onFileSelect, onFilesDelete }: FileListProps) {
  const [files, setFiles] = useState<FileItem[]>([]);
  const [selectedFiles, setSelectedFiles] = useState<Set<number>>(new Set());
  const [filter, setFilter] = useState<FileType | 'all'>('all');
  const [search, setSearch] = useState('');
  const [refreshKey, setRefreshKey] = useState(0);
  
  const { loading, withLoading } = useLoading();
  const {
    currentPage,
    totalPages,
    currentItems,
    nextPage,
    prevPage,
    hasNextPage,
    hasPrevPage,
  } = usePagination(files, 20);

  const loadFiles = async () => {
    const response = await withLoading(() =>
      fileService.getFileList(currentPage, 20, filter === 'all' ? undefined : filter, search || undefined)
    );
    
    if (response.success && response.data) {
      setFiles(response.data.files);
    }
  };

  useEffect(() => {
    loadFiles();
  }, [currentPage, filter, search, refreshKey]);

  const handleSelectFile = (file: FileItem) => {
    onFileSelect?.(file);
  };

  const handleToggleSelect = (id: number, e: React.MouseEvent) => {
    e.stopPropagation();
    setSelectedFiles((prev) => {
      const newSet = new Set(prev);
      if (newSet.has(id)) {
        newSet.delete(id);
      } else {
        newSet.add(id);
      }
      return newSet;
    });
  };

  const handleDeleteFile = async (id: number, e: React.MouseEvent) => {
    e.stopPropagation();
    if (!confirm('确定要删除这个文件吗？')) return;

    try {
      await withLoading(() => fileService.deleteFile(id));
      setRefreshKey((prev) => prev + 1);
      onFilesDelete?.([id]);
    } catch (error) {
      console.error('Delete failed:', error);
    }
  };

  const handleBatchDelete = async () => {
    if (selectedFiles.size === 0) return;
    if (!confirm(`确定要删除选中的 ${selectedFiles.size} 个文件吗？`)) return;

    try {
      await withLoading(() => fileService.batchDeleteFiles(Array.from(selectedFiles)));
      setSelectedFiles(new Set());
      setRefreshKey((prev) => prev + 1);
      onFilesDelete?.(Array.from(selectedFiles));
    } catch (error) {
      console.error('Batch delete failed:', error);
    }
  };

  const handleSelectAll = () => {
    if (selectedFiles.size === currentItems.length) {
      setSelectedFiles(new Set());
    } else {
      setSelectedFiles(new Set(currentItems.map((f) => f.id)));
    }
  };

  const filterTypes: Array<{ value: FileType | 'all'; label: string; icon: string }> = [
    { value: 'all', label: '全部', icon: '📁' },
    { value: 'image', label: '图片', icon: '🖼️' },
    { value: 'video', label: '视频', icon: '🎬' },
    { value: 'audio', label: '音频', icon: '🎵' },
    { value: 'document', label: '文档', icon: '📄' },
  ];

  return (
    <div className="space-y-4">
      {/* 筛选和搜索 */}
      <div className="flex flex-col sm:flex-row gap-4 items-start sm:items-center justify-between">
        <div className="flex flex-wrap gap-2">
          {filterTypes.map((type) => (
            <button
              key={type.value}
              onClick={() => setFilter(type.value)}
              className={`px-3 py-1.5 rounded-lg text-sm font-medium transition-all ${
                filter === type.value
                  ? 'bg-blue-600 text-white'
                  : 'bg-white text-gray-700 hover:bg-gray-100'
              }`}
            >
              <span className="mr-1">{type.icon}</span>
              {type.label}
            </button>
          ))}
        </div>

        <div className="flex items-center gap-2 w-full sm:w-auto">
          <input
            type="text"
            placeholder="搜索文件..."
            className="flex-1 sm:w-64 px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
          
          {selectedFiles.size > 0 && (
            <button
              onClick={handleBatchDelete}
              className="px-4 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 transition-colors"
            >
              删除选中 ({selectedFiles.size})
            </button>
          )}
        </div>
      </div>

      {/* 文件列表 */}
      <div className="bg-white rounded-xl shadow-sm border border-gray-200 overflow-hidden">
        {loading ? (
          <div className="flex items-center justify-center py-12">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
          </div>
        ) : currentItems.length === 0 ? (
          <div className="text-center py-12">
            <div className="text-4xl mb-4">📭</div>
            <p className="text-gray-500">暂无文件</p>
          </div>
        ) : (
          <>
            {/* 表头 */}
            <div className="grid grid-cols-12 gap-4 px-6 py-3 bg-gray-50 border-b border-gray-200 text-sm font-medium text-gray-700">
              <div className="col-span-1">
                <input
                  type="checkbox"
                  checked={selectedFiles.size === currentItems.length && currentItems.length > 0}
                  onChange={handleSelectAll}
                  className="rounded border-gray-300"
                />
              </div>
              <div className="col-span-5">文件名</div>
              <div className="col-span-2">类型</div>
              <div className="col-span-2">大小</div>
              <div className="col-span-2">上传时间</div>
            </div>

            {/* 文件列表 */}
            <div className="divide-y divide-gray-200">
              {currentItems.map((file) => (
                <div
                  key={file.id}
                  onClick={() => handleSelectFile(file)}
                  className="grid grid-cols-12 gap-4 px-6 py-4 hover:bg-gray-50 cursor-pointer transition-colors"
                >
                  <div className="col-span-1 flex items-center">
                    <input
                      type="checkbox"
                      checked={selectedFiles.has(file.id)}
                      onClick={(e) => handleToggleSelect(file.id, e)}
                      className="rounded border-gray-300"
                    />
                  </div>
                  <div className="col-span-5 flex items-center gap-3">
                    <span className="text-xl">{getFileIcon(file.file_type)}</span>
                    <span className="truncate font-medium text-gray-900">{file.filename}</span>
                  </div>
                  <div className="col-span-2 flex items-center">
                    <span className="text-sm text-gray-600">{file.file_type}</span>
                  </div>
                  <div className="col-span-2 flex items-center">
                    <span className="text-sm text-gray-600">{formatFileSize(file.file_size)}</span>
                  </div>
                  <div className="col-span-2 flex items-center gap-2">
                    <span className="text-sm text-gray-600">{formatDate(file.created_at)}</span>
                    <button
                      onClick={(e) => handleDeleteFile(file.id, e)}
                      className="text-red-600 hover:text-red-700 text-sm"
                    >
                      删除
                    </button>
                  </div>
                </div>
              ))}
            </div>
          </>
        )}
      </div>

      {/* 分页 */}
      {totalPages > 1 && (
        <div className="flex items-center justify-between">
          <p className="text-sm text-gray-600">
            第 {currentPage} 页，共 {totalPages} 页
          </p>
          <div className="flex gap-2">
            <button
              onClick={prevPage}
              disabled={!hasPrevPage}
              className="px-4 py-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              上一页
            </button>
            <button
              onClick={nextPage}
              disabled={!hasNextPage}
              className="px-4 py-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              下一页
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
