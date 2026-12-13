import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowUpDown, Briefcase, Plus } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import type { JobCategory } from '../../types/admin';
import { formatInr } from '../../utils/format';

const ALL_CONTRACTS: ('fixed' | 'per_hour' | 'per_sqft' | 'per_work')[] = ['fixed', 'per_hour', 'per_sqft', 'per_work'];
const ALL_DOCS = ['aadhaar', 'skill_certificate', 'driving_license'];

export function CategoriesPage() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const { data: categories = [] } = useQuery({
    queryKey: ['admin-categories', user?.role],
    queryFn: () => adminApi.getCategories(user!.role),
    enabled: Boolean(user),
  });

  const [editing, setEditing] = useState<JobCategory | null>(null);
  const [message, setMessage] = useState('');

  useEffect(() => {
    if (!editing && categories.length > 0) {
      setEditing(categories.find((c) => c.id === 'c_ac') ?? categories[0]);
    }
  }, [categories, editing]);

  const toggleMut = useMutation({
    mutationFn: (id: string) => adminApi.toggleCategoryActive(user!.role, user!.name, id),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-categories'] }),
  });

  const saveMut = useMutation({
    mutationFn: (cat: JobCategory) => adminApi.saveCategory(user!.role, user!.name, cat),
    onSuccess: (saved) => {
      qc.invalidateQueries({ queryKey: ['admin-categories'] });
      setEditing(saved);
      setMessage(`Saved "${saved.name}" category rules.`);
    },
    onError: (err: Error) => setMessage(err.message),
  });

  const handleAddNew = () => {
    setEditing({
      id: '',
      name: '',
      icon: 'briefcase',
      description: '',
      workersCount: 0,
      minHourlyPaise: 24900,
      maxHourlyPaise: 44900,
      contractTypesAllowed: ['fixed', 'per_hour'],
      requiredDocuments: ['aadhaar'],
      isActive: true,
      sortOrder: categories.length + 1,
    });
  };

  const toggleContract = (ct: 'fixed' | 'per_hour' | 'per_sqft' | 'per_work') => {
    if (!editing) return;
    const has = editing.contractTypesAllowed.includes(ct);
    const next = has
      ? editing.contractTypesAllowed.filter((x) => x !== ct)
      : [...editing.contractTypesAllowed, ct];
    setEditing({ ...editing, contractTypesAllowed: next });
  };

  const toggleDoc = (doc: string) => {
    if (!editing) return;
    const has = editing.requiredDocuments.includes(doc);
    const next = has ? editing.requiredDocuments.filter((x) => x !== doc) : [...editing.requiredDocuments, doc];
    setEditing({ ...editing, requiredDocuments: next });
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (editing) saveMut.mutate(editing);
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Job categories</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Control the {categories.length} services customers can book and the rules for each.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <button
            type="button"
            onClick={() => setMessage('Category order synced with Works tab grid.')}
            className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2"
          >
            <ArrowUpDown className="w-4 h-4" /> Reorder
          </button>
          <button type="button" onClick={handleAddNew} className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2">
            <Plus className="w-4 h-4" /> Add category
          </button>
        </div>
      </div>

      {message && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-success)', color: 'var(--zg-success)' }}>
          <span>{message}</span>
          <button type="button" onClick={() => setMessage('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        {/* Table */}
        <div className="lg:col-span-8 zg-card overflow-x-auto max-h-[680px] overflow-y-auto">
          <table className="w-full text-left border-collapse">
            <thead className="sticky top-0 z-10" style={{ backgroundColor: 'var(--zg-surface)' }}>
              <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-3.5 px-4">Category</th>
                <th className="py-3.5 px-4">Workers</th>
                <th className="py-3.5 px-4">Hourly range</th>
                <th className="py-3.5 px-4">Active</th>
                <th className="py-3.5 px-4 text-right">Edit</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {categories.map((cat) => (
                <tr key={cat.id} className="hover:bg-black/[0.02] dark:hover:bg-white/[0.02]" style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3 px-4 font-bold">
                    <div className="flex items-center gap-2.5">
                      <span className="w-7 h-7 rounded-lg flex items-center justify-center" style={{ backgroundColor: 'var(--zg-danger-bg)', color: 'var(--zg-red)' }}>
                        <Briefcase className="w-3.5 h-3.5" />
                      </span>
                      <span>{cat.name}</span>
                    </div>
                  </td>
                  <td className="py-3 px-4">{cat.workersCount}</td>
                  <td className="py-3 px-4" style={{ color: 'var(--zg-text-secondary)' }}>
                    {formatInr(cat.minHourlyPaise)} to {formatInr(cat.maxHourlyPaise)}
                  </td>
                  <td className="py-3 px-4">
                    <button
                      type="button"
                      role="switch"
                      aria-checked={cat.isActive}
                      aria-label={`Toggle ${cat.name} active`}
                      onClick={() => toggleMut.mutate(cat.id)}
                      className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center"
                      style={{
                        backgroundColor: cat.isActive ? '#12A150' : 'var(--zg-line)',
                        justifyContent: cat.isActive ? 'flex-end' : 'flex-start',
                      }}
                    >
                      <span className="w-5 h-5 rounded-full bg-white shadow" />
                    </button>
                  </td>
                  <td className="py-3 px-4 text-right">
                    <button
                      type="button"
                      onClick={() => setEditing({ ...cat })}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                      style={{ minHeight: 32 }}
                    >
                      Edit
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Right Edit Panel */}
        {editing && (
          <form onSubmit={handleSubmit} className="lg:col-span-4 zg-card p-5 space-y-4">
            <h2 className="text-[15px] font-extrabold">
              {editing.id ? `Edit category: ${editing.name}` : 'New category'}
            </h2>
            <div>
              <label className="block text-[12px] font-bold mb-1">Category name</label>
              <input
                required
                value={editing.name}
                onChange={(e) => setEditing({ ...editing, name: e.target.value })}
                className="zg-input w-full px-3 py-2 text-[13.5px]"
              />
            </div>
            <div>
              <label className="block text-[12px] font-bold mb-1">Description</label>
              <textarea
                rows={2}
                value={editing.description}
                onChange={(e) => setEditing({ ...editing, description: e.target.value })}
                className="zg-input w-full px-3 py-2 text-[13px]"
              />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-[12px] font-bold mb-1">Min hourly (₹)</label>
                <input
                  type="number"
                  min={50}
                  value={Math.round(editing.minHourlyPaise / 100)}
                  onChange={(e) => setEditing({ ...editing, minHourlyPaise: Number(e.target.value) * 100 })}
                  className="zg-input w-full px-3 py-2 text-[13.5px]"
                />
              </div>
              <div>
                <label className="block text-[12px] font-bold mb-1">Max hourly (₹)</label>
                <input
                  type="number"
                  min={50}
                  value={Math.round(editing.maxHourlyPaise / 100)}
                  onChange={(e) => setEditing({ ...editing, maxHourlyPaise: Number(e.target.value) * 100 })}
                  className="zg-input w-full px-3 py-2 text-[13.5px]"
                />
              </div>
            </div>

            <div>
              <p className="text-[12px] font-bold mb-2">Contract types allowed</p>
              <div className="flex flex-wrap gap-2">
                {ALL_CONTRACTS.map((ct) => {
                  const selected = editing.contractTypesAllowed.includes(ct);
                  return (
                    <button
                      key={ct}
                      type="button"
                      onClick={() => toggleContract(ct)}
                      className="zg-chip px-3 py-1.5 text-[12px] font-bold border"
                      style={{
                        backgroundColor: selected ? 'var(--zg-red)' : 'var(--zg-surface)',
                        borderColor: selected ? 'var(--zg-red)' : 'var(--zg-line)',
                        color: selected ? '#FFFFFF' : 'var(--zg-text-secondary)',
                      }}
                    >
                      {ct === 'per_sqft' ? 'Per sq.ft' : ct.replace('_', ' ').replace(/^\w/, (c) => c.toUpperCase())}
                    </button>
                  );
                })}
              </div>
            </div>

            <div>
              <p className="text-[12px] font-bold mb-2">Required documents</p>
              <div className="flex flex-wrap gap-2">
                {ALL_DOCS.map((doc) => {
                  const selected = editing.requiredDocuments.includes(doc);
                  return (
                    <button
                      key={doc}
                      type="button"
                      onClick={() => toggleDoc(doc)}
                      className="zg-chip px-3 py-1.5 text-[12px] font-bold border"
                      style={{
                        backgroundColor: selected ? 'var(--zg-red)' : 'var(--zg-surface)',
                        borderColor: selected ? 'var(--zg-red)' : 'var(--zg-line)',
                        color: selected ? '#FFFFFF' : 'var(--zg-text-secondary)',
                      }}
                    >
                      {doc.replace('_', ' ').replace(/^\w/, (c) => c.toUpperCase())}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="flex items-center gap-2.5 pt-2">
              <button type="submit" className="zg-btn-primary px-4 py-2 text-[13px] flex-1">
                Save changes
              </button>
              <button
                type="button"
                onClick={() => setEditing(categories.find((c) => c.id === editing.id) ?? categories[0])}
                className="zg-btn-secondary px-4 py-2 text-[13px]"
              >
                Cancel
              </button>
            </div>
          </form>
        )}
      </div>
    </div>
  );
}
