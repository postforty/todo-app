'use client';

import React from 'react';
import { CheckCircle2, ListTodo } from 'lucide-react';

interface Props {
  totalCount: number;
  completedCount: number;
}

export default function TodoHeader({ totalCount, completedCount }: Props) {
  // 오늘 날짜 표시 (예: 2026년 11월 29일)
  const today = new Date().toLocaleDateString('ko-KR', {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
    weekday: 'long',
  });

  const activeCount = totalCount - completedCount;

  return (
    <header className="mb-8">
      <div className="flex items-center justify-between mb-2">
        <div className="flex items-center gap-3">
          <div className="p-3 bg-blue-600 text-white rounded-2xl shadow-md shadow-blue-200">
            <ListTodo className="w-7 h-7" />
          </div>
          <div>
            <h1 className="text-2xl font-bold text-gray-900 tracking-tight">
              오늘의 할 일
            </h1>
            <p className="text-sm text-gray-700 font-medium">{today}</p>
          </div>
        </div>

        {/* 상태 요약 배지 */}
        <div className="flex items-center gap-2">
          <div className="px-3 py-1.5 bg-blue-50 text-blue-700 rounded-full text-xs font-semibold">
            진행 중 {activeCount}개
          </div>
          <div className="px-3 py-1.5 bg-emerald-50 text-emerald-700 rounded-full text-xs font-semibold flex items-center gap-1">
            <CheckCircle2 className="w-3.5 h-3.5" />
            완료 {completedCount}개
          </div>
        </div>
      </div>
    </header>
  );
}
