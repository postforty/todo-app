'use client';

import React from 'react';
import { FilterStatus } from '@/types/todo';
import { Trash2 } from 'lucide-react';

interface Props {
  currentFilter: FilterStatus;
  onChangeFilter: (filter: FilterStatus) => void;
  hasCompleted: boolean;
  onClearCompleted: () => void;
}

export default function TodoFilter({
  currentFilter,
  onChangeFilter,
  hasCompleted,
  onClearCompleted,
}: Props) {
  const filters: { key: FilterStatus; label: string }[] = [
    { key: 'all', label: '전체' },
    { key: 'active', label: '진행 중' },
    { key: 'completed', label: '완료됨' },
  ];

  return (
    <div className="flex items-center justify-between mb-4 border-b border-gray-100 pb-3">
      {/* 탭 목록 */}
      <div className="flex items-center gap-1.5">
        {filters.map((f) => {
          const isActive = currentFilter === f.key;
          return (
            <button
              key={f.key}
              onClick={() => onChangeFilter(f.key)}
              className={`px-3.5 py-1.5 text-xs font-semibold rounded-lg transition-all ${
                isActive
                  ? 'bg-gray-900 text-white shadow-xs'
                  : 'text-gray-700 hover:text-gray-900 hover:bg-gray-100'
              }`}
            >
              {f.label}
            </button>
          );
        })}
      </div>

      {/* 완료된 항목 정리 버튼 */}
      {hasCompleted && (
        <button
          onClick={onClearCompleted}
          className="text-xs text-rose-500 hover:text-rose-600 flex items-center gap-1 px-2 py-1 rounded-md hover:bg-rose-50 transition-colors"
        >
          <Trash2 className="w-3.5 h-3.5" />
          완료 항목 정리
        </button>
      )}
    </div>
  );
}
