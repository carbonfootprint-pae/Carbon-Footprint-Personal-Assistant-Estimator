import { useState } from 'react';
import type { UserProfile, FlightEntry } from '../types';
import { saveProfile, saveFlightEntry } from '../utils/storage';
import { calculateFlightCO2 } from '../utils/detailedCalculator';
import { Zap, Plane, Calendar } from 'lucide-react';
import { toast } from 'sonner';

interface ExtraInputProps {
  profile: UserProfile;
  onUpdate: () => void;
}

export function ExtraInput({ profile, onUpdate }: ExtraInputProps) {
  // Energy
  const [electricityKwh, setElectricityKwh] = useState(
    profile.monthlyEnergy?.electricityKwh || 0
  );
  const [gasKwh, setGasKwh] = useState(profile.monthlyEnergy?.gasKwh || 0);

  // Flight
  const [flightDate, setFlightDate] = useState(new Date().toISOString().split('T')[0]);
  const [tripType, setTripType] = useState<'one-way' | 'round-trip'>('round-trip');
  const [durationHours, setDurationHours] = useState(2);

  const handleSaveEnergy = () => {
    const updatedProfile: UserProfile = {
      ...profile,
      monthlyEnergy: {
        electricityKwh,
        gasKwh: gasKwh > 0 ? gasKwh : undefined,
        lastUpdated: new Date().toISOString().split('T')[0].slice(0, 7), // YYYY-MM
      },
    };

    saveProfile(updatedProfile);
    toast.success('Energy data updated!');
    onUpdate();
  };

  const handleSaveFlight = () => {
    const co2 = calculateFlightCO2(tripType, durationHours);

    const flight: FlightEntry = {
      id: crypto.randomUUID(),
      userId: profile.id,
      date: flightDate,
      tripType,
      durationHours,
      calculatedCO2: co2,
      createdAt: new Date().toISOString(),
    };

    saveFlightEntry(flight);
    toast.success('Flight logged!', {
      description: `${co2} kg CO₂`,
    });

    // Reset flight form
    setFlightDate(new Date().toISOString().split('T')[0]);
    setTripType('round-trip');
    setDurationHours(2);

    onUpdate();
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h2 className="text-[#1B5E20]">Extra Inputs</h2>
        <p className="text-[#424242]">Occasional entries for energy and flights</p>
      </div>

      {/* Home Energy */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#FFB74D] rounded-2xl flex items-center justify-center shadow-md">
            <Zap className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">⚡ Home Energy (Monthly)</h3>
            <p className="text-sm text-[#424242]">Update from your utility bills</p>
          </div>
        </div>

        <div className="space-y-4">
          <div>
            <label className="text-sm text-[#424242] mb-2 block">
              Electricity (kWh per month)
            </label>
            <input
              type="number"
              min="0"
              value={electricityKwh}
              onChange={(e) => setElectricityKwh(parseInt(e.target.value) || 0)}
              placeholder="e.g., 300"
              className="w-full px-4 py-3 rounded-2xl border-2 border-gray-200 focus:border-[#FFB74D] focus:outline-none"
            />
            <p className="text-xs text-[#424242] mt-1">
              Check your electricity bill for monthly usage
            </p>
          </div>

          <div>
            <label className="text-sm text-[#424242] mb-2 block">
              Gas (kWh per month) - Optional
            </label>
            <input
              type="number"
              min="0"
              value={gasKwh}
              onChange={(e) => setGasKwh(parseInt(e.target.value) || 0)}
              placeholder="e.g., 150"
              className="w-full px-4 py-3 rounded-2xl border-2 border-gray-200 focus:border-[#FFB74D] focus:outline-none"
            />
          </div>

          {profile.monthlyEnergy && (
            <div className="bg-[#FFF3E0] rounded-2xl p-3 text-sm text-[#424242]">
              💡 Last updated: {profile.monthlyEnergy.lastUpdated}
            </div>
          )}

          <button
            onClick={handleSaveEnergy}
            className="w-full bg-gradient-to-r from-[#FFB74D] to-[#FF9800] text-white py-3 rounded-2xl shadow-md hover-lift"
          >
            Save Energy Data
          </button>
        </div>
      </div>

      {/* Flights */}
      <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-12 h-12 bg-[#42A5F5] rounded-2xl flex items-center justify-center shadow-md">
            <Plane className="w-6 h-6 text-white" />
          </div>
          <div className="flex-1">
            <h3 className="text-lg text-[#1B5E20]">✈️ Flight Tracker</h3>
            <p className="text-sm text-[#424242]">Log occasional flights</p>
          </div>
        </div>

        <div className="space-y-4">
          <div>
            <label className="text-sm text-[#424242] mb-2 block">Flight Date</label>
            <div className="flex items-center gap-2 bg-white px-4 py-3 rounded-2xl border-2 border-gray-200 focus-within:border-[#42A5F5]">
              <Calendar className="w-4 h-4 text-[#424242]" />
              <input
                type="date"
                value={flightDate}
                max={new Date().toISOString().split('T')[0]}
                onChange={(e) => setFlightDate(e.target.value)}
                className="flex-1 bg-transparent text-[#1B5E20] outline-none"
              />
            </div>
          </div>

          <div>
            <label className="text-sm text-[#424242] mb-2 block">Trip Type</label>
            <div className="grid grid-cols-2 gap-3">
              <button
                onClick={() => setTripType('one-way')}
                className={`p-4 rounded-2xl border-2 transition-all ${
                  tripType === 'one-way'
                    ? 'bg-[#E3F2FD] border-[#42A5F5] shadow-md'
                    : 'bg-white border-gray-200 hover:border-[#42A5F5]'
                }`}
              >
                <div className="text-2xl mb-2">🛫</div>
                <p className="text-sm text-[#1B5E20]">One-way</p>
              </button>

              <button
                onClick={() => setTripType('round-trip')}
                className={`p-4 rounded-2xl border-2 transition-all ${
                  tripType === 'round-trip'
                    ? 'bg-[#E3F2FD] border-[#42A5F5] shadow-md'
                    : 'bg-white border-gray-200 hover:border-[#42A5F5]'
                }`}
              >
                <div className="text-2xl mb-2">🔄</div>
                <p className="text-sm text-[#1B5E20]">Round-trip</p>
              </button>
            </div>
          </div>

          <div>
            <label className="text-sm text-[#424242] mb-2 block flex items-center justify-between">
              <span>Flight Duration (hours)</span>
              <span className="text-[#1B5E20]">{durationHours}h</span>
            </label>
            <input
              type="range"
              min="0.5"
              max="20"
              step="0.5"
              value={durationHours}
              onChange={(e) => setDurationHours(parseFloat(e.target.value))}
              className="w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer accent-[#42A5F5]"
            />
            <div className="flex justify-between text-xs text-[#424242] mt-1">
              <span>0.5h</span>
              <span>10h</span>
              <span>20h</span>
            </div>
          </div>

          <div className="bg-[#E3F2FD] rounded-2xl p-4">
            <p className="text-sm text-[#424242] mb-1">Estimated CO₂ emissions:</p>
            <p className="text-2xl text-[#1B5E20]">
              {calculateFlightCO2(tripType, durationHours)} kg CO₂
            </p>
          </div>

          <button
            onClick={handleSaveFlight}
            className="w-full bg-gradient-to-r from-[#42A5F5] to-[#1E88E5] text-white py-3 rounded-2xl shadow-md hover-lift"
          >
            Log Flight
          </button>
        </div>
      </div>

      {/* Info Box */}
      <div className="bg-gradient-to-br from-[#E8F5E9] to-[#F1F8E9] rounded-3xl p-6 border-2 border-[#A8E063]">
        <h4 className="text-[#1B5E20] mb-2">💡 Why track these?</h4>
        <ul className="space-y-2 text-sm text-[#424242]">
          <li>• <strong>Energy bills</strong> help calculate your daily home energy footprint more accurately</li>
          <li>• <strong>Flights</strong> have significant CO₂ impact and are added to your monthly totals</li>
          <li>• Update energy monthly when you receive bills</li>
          <li>• Log flights whenever you travel by air</li>
        </ul>
      </div>
    </div>
  );
}
