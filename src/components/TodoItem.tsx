'use client';

import React from 'react';
import { Todo } from '@/types/todo';
import { Check, Trash2 } from 'lucide-react';

interface Props {
  todo: Todo;
  onToggle: (id: string) => void;
  onDelete: (id: string) => void;
}

export default function TodoItem({ todo, onToggle, onDelete }: Props) {
  return (
    <li
      className={`group flex items-center justify-between p-3.5 mb-2.5 rounded-xl border transition-all duration-200 ${
        todo.completed
          ? 'bg-gray-50/70 border-gray-100 text-gray-400'
          : 'bg-white border-gray-200/80 text-gray-800 hover:border-gray-300 hover:shadow-xs'
      }`}
    >
      <div
        onClick={() => onToggle(todo.id)}
        className="flex items-center gap-3.5 flex-1 cursor-pointer select-none"
      >
        {/* 커스텀 체크박스 */}
        <div
          className={`w-5 h-5 rounded-md border flex items-center justify-center transition-all ${
            todo.completed
              ? 'bg-emerald-500 border-emerald-500 text-white'
              : 'border-gray-300 group-hover:border-blue-400 bg-white'
          }`}
        >
          {todo.completed && <Check className="w-3.5 h-3.5 stroke-[2.5]" />}
        </div>

        {/* 할 일 텍스트 */}
        <span
          className={`text-sm md:text-base leading-relaxed break-all transition-all ${
            todo.completed ? 'line-through text-gray-400' : 'text-gray-700'
          }`}
        >
          {todo.title}
        </span>
      </div>

      {/* 삭제 버튼 */}
      <button
        onClick={() => onDelete(todo.id)}
        className="opacity-0 group-hover:opacity-100 p-1.5 text-gray-400 hover:text-rose-500 hover:bg-rose-50 rounded-lg transition-all ml-2"
        aria-label="할 일 삭제"
        title="삭제"
      >
        <Trash2 className="w-4 h-4" />
      </button>
    </li>
  );
}
