import type { DailyEntry, Badge } from '../types';
import { LineChart, Line, XAxis, YAxis, Tooltip, ResponsiveContainer, CartesianGrid } from 'recharts';
import { TrendingDown, Trophy, Calendar, BarChart3 } from 'lucide-react';

interface ProgressProps {
  dailyEntries: DailyEntry[];
  badges: Badge[];
}

export function Progress({ dailyEntries, badges }: ProgressProps) {
  // Prepare chart data (last 30 days)
  const chartData = dailyEntries
    .slice(0, 30)
    .reverse()
    .map(entry => ({
      date: new Date(entry.date).toLocaleDateString('en-US', { month: 'short', day: 'numeric' }),
      total: entry.calculatedCO2.total,
      transportation: entry.calculatedCO2.transportation,
      energy: entry.calculatedCO2.energy,
      food: entry.calculatedCO2.food,
    }));

  // Calculate stats
  const totalDaysLogged = dailyEntries.length;
  const totalCO2 = dailyEntries.reduce((sum, e) => sum + e.calculatedCO2.total, 0);
  const averageCO2 = totalDaysLogged > 0 ? Math.round(totalCO2 / totalDaysLogged) : 0;
  
  // Best day (lowest CO2)
  const bestDay = dailyEntries.length > 0 
    ? dailyEntries.reduce((best, current) => 
        current.calculatedCO2.total < best.calculatedCO2.total ? current : best
      )
    : null;

  // Current streak
  let streak = 0;
  if (dailyEntries.length > 0) {
    const sorted = [...dailyEntries].sort((a, b) => b.date.localeCompare(a.date));
    const today = new Date().toISOString().split('T')[0];
    
    if (sorted[0].date === today || sorted[0].date === new Date(Date.now() - 86400000).toISOString().split('T')[0]) {
      streak = 1;
      for (let i = 0; i < sorted.length - 1; i++) {
        const current = new Date(sorted[i].date);
        const next = new Date(sorted[i + 1].date);
        const diffDays = Math.floor((current.getTime() - next.getTime()) / (1000 * 60 * 60 * 24));
        if (diffDays === 1) {
          streak++;
        } else {
          break;
        }
      }
    }
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center gap-3">
        <div className="w-12 h-12 bg-gradient-to-br from-[#4FC3F7] to-[#0288D1] rounded-full flex items-center justify-center shadow-md">
          <TrendingDown className="w-6 h-6 text-white" />
        </div>
        <div>
          <h2 className="text-[#1B5E20]">Your Progress</h2>
          <p className="text-[#424242]">Track your journey to lower emissions</p>
        </div>
      </div>

      {dailyEntries.length === 0 ? (
        <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-12 text-center shadow-lg">
          <div className="text-6xl mb-4">📈</div>
          <h3 className="text-2xl text-[#1B5E20] mb-2">No progress data yet</h3>
          <p className="text-[#424242]">
            Start logging daily to see your progress over time
          </p>
        </div>
      ) : (
        <>
          {/* Quick Stats */}
          <div className="grid sm:grid-cols-4 gap-4">
            <div className="bg-white/80 backdrop-blur-sm rounded-2xl p-6 shadow-lg hover-lift">
              <div className="flex items-center gap-2 mb-2">
                <Calendar className="w-5 h-5 text-[#4FC3F7]" />
                <p className="text-sm text-[#424242]">Days Logged</p>
              </div>
              <p className="text-3xl text-[#1B5E20]">{totalDaysLogged}</p>
            </div>

            <div className="bg-white/80 backdrop-blur-sm rounded-2xl p-6 shadow-lg hover-lift">
              <div className="flex items-center gap-2 mb-2">
                <BarChart3 className="w-5 h-5 text-[#FFB74D]" />
                <p className="text-sm text-[#424242]">Avg per Day</p>
              </div>
              <p className="text-3xl text-[#1B5E20]">{averageCO2}</p>
              <p className="text-xs text-[#424242]">kg CO₂</p>
            </div>

            <div className="bg-white/80 backdrop-blur-sm rounded-2xl p-6 shadow-lg hover-lift">
              <div className="flex items-center gap-2 mb-2">
                <Trophy className="w-5 h-5 text-[#A8E063]" />
                <p className="text-sm text-[#424242]">Best Day</p>
              </div>
              <p className="text-3xl text-[#1B5E20]">{bestDay?.calculatedCO2.total || 0}</p>
              <p className="text-xs text-[#424242]">kg CO₂</p>
            </div>

            <div className="bg-gradient-to-br from-[#FFB74D] to-[#F57C00] rounded-2xl p-6 shadow-lg hover-lift text-white">
              <div className="flex items-center gap-2 mb-2">
                <span className="text-2xl">🔥</span>
                <p className="text-sm opacity-90">Current Streak</p>
              </div>
              <p className="text-3xl">{streak}</p>
              <p className="text-xs opacity-75">days in a row</p>
            </div>
          </div>

          {/* Trend Chart */}
          {chartData.length > 0 && (
            <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
              <h3 className="text-lg text-[#1B5E20] mb-4">Emissions Over Time</h3>
              <ResponsiveContainer width="100%" height={300}>
                <LineChart data={chartData}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#E0E0E0" />
                  <XAxis 
                    dataKey="date" 
                    stroke="#424242" 
                    style={{ fontSize: '12px' }}
                  />
                  <YAxis 
                    stroke="#424242" 
                    style={{ fontSize: '12px' }}
                    label={{ value: 'kg CO₂', angle: -90, position: 'insideLeft' }}
                  />
                  <Tooltip 
                    contentStyle={{ 
                      backgroundColor: 'white', 
                      border: '1px solid #E0E0E0',
                      borderRadius: '12px',
                      padding: '12px'
                    }}
                  />
                  <Line 
                    type="monotone" 
                    dataKey="total" 
                    stroke="#A8E063" 
                    strokeWidth={3}
                    dot={{ fill: '#A8E063', r: 4 }}
                    name="Total CO₂"
                  />
                  <Line 
                    type="monotone" 
                    dataKey="transportation" 
                    stroke="#4FC3F7" 
                    strokeWidth={2}
                    name="Transport"
                  />
                  <Line 
                    type="monotone" 
                    dataKey="energy" 
                    stroke="#FFB74D" 
                    strokeWidth={2}
                    name="Energy"
                  />
                  <Line 
                    type="monotone" 
                    dataKey="food" 
                    stroke="#66BB6A" 
                    strokeWidth={2}
                    name="Food"
                  />
                </LineChart>
              </ResponsiveContainer>
            </div>
          )}

          {/* Badges */}
          <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
            <h3 className="text-lg text-[#1B5E20] mb-4 flex items-center gap-2">
              <Trophy className="w-5 h-5 text-[#F57C00]" />
              Achievements
            </h3>
            
            <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {badges.map(badge => (
                <div
                  key={badge.id}
                  className={`p-4 rounded-2xl border-2 transition-all ${
                    badge.earned
                      ? 'bg-gradient-to-br from-[#FFF9C4] to-[#F9E79F] border-[#F57C00] shadow-md'
                      : 'bg-gray-50 border-gray-200 opacity-60'
                  }`}
                >
                  <div className="text-3xl mb-2">{badge.icon}</div>
                  <h4 className="text-sm text-[#1B5E20]">{badge.name}</h4>
                  <p className="text-xs text-[#424242] mt-1">{badge.description}</p>
                  {badge.earned && badge.earnedDate && (
                    <p className="text-xs text-[#F57C00] mt-2">
                      ✓ Earned {new Date(badge.earnedDate).toLocaleDateString()}
                    </p>
                  )}
                </div>
              ))}
            </div>
          </div>
        </>
      )}
    </div>
  );
}