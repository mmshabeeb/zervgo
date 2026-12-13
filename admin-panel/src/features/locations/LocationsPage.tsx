import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Plus, Upload } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import type { ServiceCity } from '../../types/admin';

export function LocationsPage() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const [selectedCity, setSelectedCity] = useState<ServiceCity | null>(null);
  const [addOpen, setAddOpen] = useState(false);
  const [newCityName, setNewCityName] = useState('');
  const [newCityState, setNewCityState] = useState('');
  const [notice, setNotice] = useState('');

  const { data } = useQuery({
    queryKey: ['admin-locations', user?.role],
    queryFn: () => adminApi.getLocations(user!.role),
    enabled: Boolean(user),
  });

  const toggleLiveMut = useMutation({
    mutationFn: (cityId: string) => adminApi.toggleCityLive(user!.role, user!.name, cityId),
    onSuccess: (city) => {
      qc.invalidateQueries({ queryKey: ['admin-locations'] });
      setNotice(`${city.name} is now ${city.isLive ? 'Live' : 'Paused (active orders will finish)'}.`);
    },
  });

  const rulesMut = useMutation({
    mutationFn: (next: { maxTravelRadiusKm: number; autoAssignNearest: boolean }) =>
      adminApi.updateServiceRules(user!.role, user!.name, next),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-locations'] }),
  });

  const addCityMut = useMutation({
    mutationFn: () => adminApi.addCity(user!.role, user!.name, newCityName, newCityState),
    onSuccess: (city) => {
      qc.invalidateQueries({ queryKey: ['admin-locations'] });
      setAddOpen(false);
      setNewCityName('');
      setNewCityState('');
      setNotice(`Added ${city.name}. Configure areas before turning Live.`);
    },
  });

  const cities = data?.cities ?? [];
  const rules = data?.rules ?? { maxTravelRadiusKm: 25, autoAssignNearest: false };
  const mapCity = selectedCity ?? cities[0];

  const handleAddSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    addCityMut.mutate();
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Locations</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Choose the cities and areas where ZervGo is live.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <button
            type="button"
            onClick={() => setNotice('CSV/GeoJSON area import wizard ready (demo: 48 Bengaluru polygons loaded).')}
            className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2"
          >
            <Upload className="w-4 h-4" /> Import areas
          </button>
          <button type="button" onClick={() => setAddOpen(true)} className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2">
            <Plus className="w-4 h-4" /> Add city
          </button>
        </div>
      </div>

      {notice && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-info)', color: 'var(--zg-info)' }}>
          <span>{notice}</span>
          <button type="button" onClick={() => setNotice('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        {/* Left: Cities Table + Service Rules */}
        <div className="lg:col-span-7 space-y-5">
          <div className="zg-card overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                  <th className="py-3.5 px-4">City</th>
                  <th className="py-3.5 px-4">Areas</th>
                  <th className="py-3.5 px-4">Workers</th>
                  <th className="py-3.5 px-4">Live</th>
                  <th className="py-3.5 px-4 text-right">Manage</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
                {cities.map((c) => (
                  <tr key={c.id} style={{ borderColor: 'var(--zg-line)' }}>
                    <td className="py-3.5 px-4">
                      <p className="font-bold">{c.name}</p>
                      <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>{c.state}</p>
                    </td>
                    <td className="py-3.5 px-4">{c.areasCount} areas</td>
                    <td className="py-3.5 px-4 font-semibold">{c.workersCount}</td>
                    <td className="py-3.5 px-4">
                      <button
                        type="button"
                        role="switch"
                        aria-checked={c.isLive}
                        aria-label={`Toggle ${c.name} live`}
                        onClick={() => toggleLiveMut.mutate(c.id)}
                        className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center"
                        style={{
                          backgroundColor: c.isLive ? '#12A150' : 'var(--zg-line)',
                          justifyContent: c.isLive ? 'flex-end' : 'flex-start',
                        }}
                      >
                        <span className="w-5 h-5 rounded-full bg-white shadow" />
                      </button>
                    </td>
                    <td className="py-3.5 px-4 text-right">
                      <button
                        type="button"
                        onClick={() => setSelectedCity(c)}
                        className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                        style={{ minHeight: 32 }}
                      >
                        Manage
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <section className="zg-card p-5 space-y-4">
            <h2 className="text-[15px] font-extrabold">Service rules</h2>
            <div className="flex items-center justify-between gap-4 text-[13.5px]">
              <span style={{ color: 'var(--zg-text-secondary)' }}>Max travel radius workers can set</span>
              <span className="font-extrabold">{rules.maxTravelRadiusKm} km</span>
            </div>
            <div className="flex items-center justify-between gap-4 text-[13.5px]">
              <span style={{ color: 'var(--zg-text-secondary)' }}>Auto-assign nearest verified worker (BR-ADM-03)</span>
              <button
                type="button"
                role="switch"
                aria-checked={rules.autoAssignNearest}
                aria-label="Toggle auto-assign nearest verified worker"
                onClick={() => rulesMut.mutate({ ...rules, autoAssignNearest: !rules.autoAssignNearest })}
                className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center"
                style={{
                  backgroundColor: rules.autoAssignNearest ? '#12A150' : 'var(--zg-line)',
                  justifyContent: rules.autoAssignNearest ? 'flex-end' : 'flex-start',
                }}
              >
                <span className="w-5 h-5 rounded-full bg-white shadow" />
              </button>
            </div>
          </section>
        </div>

        {/* Right: Coverage Map Preview */}
        <section className="lg:col-span-5 zg-card p-5 space-y-3">
          <h2 className="text-[14px] font-extrabold">Coverage map · {mapCity?.name ?? 'Bengaluru'}</h2>
          <div
            className="h-72 rounded-2xl border relative overflow-hidden flex items-center justify-center"
            style={{ backgroundColor: 'var(--zg-surface-muted)', borderColor: 'var(--zg-line)' }}
          >
            {/* Subtle street grid lines */}
            <div className="absolute inset-0 opacity-20" style={{ backgroundImage: 'linear-gradient(to right, var(--zg-line) 1px, transparent 1px), linear-gradient(to bottom, var(--zg-line) 1px, transparent 1px)', backgroundSize: '36px 36px' }} />
            {/* Active zone */}
            <div className="w-44 h-44 rounded-full border-2 border-dashed flex items-center justify-center relative" style={{ borderColor: 'var(--zg-red)', backgroundColor: 'rgba(232,33,42,0.12)' }}>
              <span className="w-3 h-3 rounded-full" style={{ backgroundColor: 'var(--zg-red)' }} />
            </div>
            {/* Pilot zone */}
            <div className="w-24 h-24 rounded-full border-2 border-dashed flex items-center justify-center absolute top-6 right-8" style={{ borderColor: '#12A150', backgroundColor: 'rgba(18,161,80,0.14)' }}>
              <span className="w-2.5 h-2.5 rounded-full bg-[#12A150]" />
            </div>
          </div>
          <div className="flex items-center gap-4 text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
            <span className="inline-flex items-center gap-1.5">
              <span className="w-2.5 h-2.5 rounded-full" style={{ backgroundColor: 'var(--zg-red)' }} /> Active zone
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span className="w-2.5 h-2.5 rounded-full bg-[#12A150]" /> Pilot zone
            </span>
          </div>
          {mapCity && mapCity.areas.length > 0 && (
            <div className="pt-2 border-t flex flex-wrap gap-1.5" style={{ borderColor: 'var(--zg-line)' }}>
              {mapCity.areas.map((a) => (
                <span key={a} className="zg-chip px-2.5 py-1 text-[11.5px] font-semibold border" style={{ borderColor: 'var(--zg-line)' }}>
                  {a}
                </span>
              ))}
            </div>
          )}
        </section>
      </div>

      {/* Add City Modal */}
      <Modal open={addOpen} onClose={() => setAddOpen(false)} title="Add city" subtitle="Create a new service city (starts paused until areas are configured).">
        <form onSubmit={handleAddSubmit} className="space-y-3.5">
          <div>
            <label className="block text-[12px] font-bold mb-1">City name</label>
            <input required value={newCityName} onChange={(e) => setNewCityName(e.target.value)} placeholder="e.g. Chennai" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">State</label>
            <input required value={newCityState} onChange={(e) => setNewCityState(e.target.value)} placeholder="e.g. Tamil Nadu" className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setAddOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="submit" className="zg-btn-primary px-4 py-2 text-[13px]">Save city</button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
