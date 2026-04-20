import { useState } from 'react';
import type { UserProfile } from '../types';
import { ChevronRight, ChevronLeft, AlertCircle, AlertTriangle } from 'lucide-react';

interface OnboardingProps {
  onComplete: (profile: UserProfile) => void;
}

interface ValidationErrors {
  [key: string]: string;
}

interface ValidationWarnings {
  [key: string]: string;
}

export function Onboarding({ onComplete }: OnboardingProps) {
  const [step, setStep] = useState(1);
  const [errors, setErrors] = useState<ValidationErrors>({});
  const [warnings, setWarnings] = useState<ValidationWarnings>({});
  const [formData, setFormData] = useState({
    name: '',
    country: '',
    region: '',
    age: 30,
    carType: 'none' as const,
    monthlyKm: 0,
    publicTransitHours: 0,
    bikingWalkingDays: 0,
    flightsPerYear: 0,
    monthlyElectricity: 300,
    fuelType: 'electricity' as const,
    heatingSource: 'electric' as const,
    dietType: 'omnivore' as const,
    beefMealsPerWeek: 2,
    dairyServingsPerDay: 2,
    householdSize: 1,
  });

  const totalSteps = 5;

  const countries = [
    'Afghanistan',
    'Albania',
    'Algeria',
    'Andorra',
    'Angola',
    'Antigua & Deps',
    'Argentina',
    'Armenia',
    'Australia',
    'Austria',
    'Azerbaijan',
    'Bahamas',
    'Bahrain',
    'Bangladesh',
    'Barbados',
    'Belarus',
    'Belgium',
    'Belize',
    'Benin',
    'Bhutan',
    'Bolivia',
    'Bosnia Herzegovina',
    'Botswana',
    'Brazil',
    'Brunei',
    'Bulgaria',
    'Burkina',
    'Burundi',
    'Cambodia',
    'Cameroon',
    'Canada',
    'Cape Verde',
    'Central African Rep',
    'Chad',
    'Chile',
    'China',
    'Colombia',
    'Comoros',
    'Congo',
    'Congo {Democratic Rep}',
    'Costa Rica',
    'Croatia',
    'Cuba',
    'Cyprus',
    'Czech Republic',
    'Denmark',
    'Djibouti',
    'Dominica',
    'Dominican Republic',
    'East Timor',
    'Ecuador',
    'Egypt',
    'El Salvador',
    'Equatorial Guinea',
    'Eritrea',
    'Estonia',
    'Ethiopia',
    'Fiji',
    'Finland',
    'France',
    'Gabon',
    'Gambia',
    'Georgia',
    'Germany',
    'Ghana',
    'Greece',
    'Grenada',
    'Guatemala',
    'Guinea',
    'Guinea-Bissau',
    'Guyana',
    'Haiti',
    'Honduras',
    'Hungary',
    'Iceland',
    'India',
    'Indonesia',
    'Iran',
    'Iraq',
    'Ireland {Republic}',
    'Israel',
    'Italy',
    'Ivory Coast',
    'Jamaica',
    'Japan',
    'Jordan',
    'Kazakhstan',
    'Kenya',
    'Kiribati',
    'Korea North',
    'Korea South',
    'Kosovo',
    'Kuwait',
    'Kyrgyzstan',
    'Laos',
    'Latvia',
    'Lebanon',
    'Lesotho',
    'Liberia',
    'Libya',
    'Liechtenstein',
    'Lithuania',
    'Luxembourg',
    'Macedonia',
    'Madagascar',
    'Malawi',
    'Malaysia',
    'Maldives',
    'Mali',
    'Malta',
    'Marshall Islands',
    'Mauritania',
    'Mauritius',
    'Mexico',
    'Micronesia',
    'Moldova',
    'Monaco',
    'Mongolia',
    'Montenegro',
    'Morocco',
    'Mozambique',
    'Myanmar, {Burma}',
    'Namibia',
    'Nauru',
    'Nepal',
    'Netherlands',
    'New Zealand',
    'Nicaragua',
    'Niger',
    'Nigeria',
    'Norway',
    'Oman',
    'Pakistan',
    'Palau',
    'Panama',
    'Papua New Guinea',
    'Paraguay',
    'Peru',
    'Philippines',
    'Poland',
    'Portugal',
    'Qatar',
    'Romania',
    'Russian Federation',
    'Rwanda',
    'St Kitts & Nevis',
    'St Lucia',
    'Saint Vincent & the Grenadines',
    'Samoa',
    'San Marino',
    'Sao Tome & Principe',
    'Saudi Arabia',
    'Senegal',
    'Serbia',
    'Seychelles',
    'Sierra Leone',
    'Singapore',
    'Slovakia',
    'Slovenia',
    'Solomon Islands',
    'Somalia',
    'South Africa',
    'South Sudan',
    'Spain',
    'Sri Lanka',
    'Sudan',
    'Suriname',
    'Swaziland',
    'Sweden',
    'Switzerland',
    'Syria',
    'Taiwan',
    'Tajikistan',
    'Tanzania',
    'Thailand',
    'Togo',
    'Tonga',
    'Trinidad & Tobago',
    'Tunisia',
    'Turkey',
    'Turkmenistan',
    'Tuvalu',
    'Uganda',
    'Ukraine',
    'United Arab Emirates',
    'United Kingdom',
    'United States',
    'Uruguay',
    'Uzbekistan',
    'Vanuatu',
    'Vatican City',
    'Venezuela',
    'Vietnam',
    'Yemen',
    'Zambia',
    'Zimbabwe',
  ];

  const validateName = (name: string): string | null => {
    const trimmedName = name.trim();
    if (!trimmedName) {
      return "Please enter your full name.";
    }
    if (trimmedName.length < 2 || trimmedName.length > 50) {
      return "Name must be between 2 and 50 characters.";
    }
    if (!/^[a-zA-Z\s\-]+$/.test(trimmedName)) {
      return "Name can only contain letters, spaces, and hyphens.";
    }
    return null;
  };

  const capitalizeName = (name: string): string => {
    return name.trim().split(' ').map(word => 
      word.charAt(0).toUpperCase() + word.slice(1).toLowerCase()
    ).join(' ');
  };

  const validateCountry = (country: string): string | null => {
    if (!country) {
      return "Please select a valid country.";
    }
    if (!countries.includes(country)) {
      return "Please select a valid country from the list.";
    }
    return null;
  };

  const validateRegion = (region: string): string | null => {
    const trimmedRegion = region.trim();
    if (!trimmedRegion) {
      return "Please enter your region or state.";
    }
    return null;
  };

  const validateHouseholdSize = (size: number): { error: string | null; warning: string | null } => {
    if (size < 1 || size > 15) {
      return { error: "Household size must be between 1 and 15.", warning: null };
    }
    if (size > 8) {
      return { error: null, warning: "Large households may affect per-person accuracy." };
    }
    return { error: null, warning: null };
  };

  const validatePublicTransit = (hours: number): { error: string | null; warning: string | null } => {
    if (hours < 0 || hours > 80) {
      return { error: "Public transit hours must be between 0 and 80 per week.", warning: null };
    }
    if (hours > 40) {
      return { error: null, warning: "This seems high—please double-check." };
    }
    return { error: null, warning: null };
  };

  const validateBikingDays = (days: number): string | null => {
    if (days < 0 || days > 7) {
      return "Days must be between 0 and 7.";
    }
    return null;
  };

  const validateFlights = (flights: number): { error: string | null; warning: string | null } => {
    if (flights < 0 || flights > 30) {
      return { error: "Flights per year must be between 0 and 30.", warning: null };
    }
    if (flights > 10) {
      return { error: null, warning: "Frequent flights significantly increase emissions." };
    }
    return { error: null, warning: null };
  };

  const validateElectricity = (kwh: number): { error: string | null; warning: string | null } => {
    if (kwh < 0 || kwh > 5000) {
      return { error: "Monthly electricity must be between 0 and 5,000 kWh.", warning: null };
    }
    if (kwh > 2000) {
      return { error: null, warning: "This is higher than average for most households." };
    }
    return { error: null, warning: null };
  };

  const validateBeefMeals = (meals: number): { error: string | null; warning: string | null } => {
    if (meals < 0 || meals > 14) {
      return { error: "Beef meals must be between 0 and 14 per week.", warning: null };
    }
    if (meals > 7) {
      return { error: null, warning: "Reducing beef meals can greatly lower emissions." };
    }
    return { error: null, warning: null };
  };

  const validateDairy = (servings: number): string | null => {
    if (servings < 0 || servings > 40) {
      return "Dairy servings must be between 0 and 40 per week.";
    }
    return null;
  };

  const validateCurrentStep = (): boolean => {
    const newErrors: ValidationErrors = {};
    const newWarnings: ValidationWarnings = {};

    if (step === 1) {
      const nameError = validateName(formData.name);
      if (nameError) newErrors.name = nameError;

      const countryError = validateCountry(formData.country);
      if (countryError) newErrors.country = countryError;

      const regionError = validateRegion(formData.region);
      if (regionError) newErrors.region = regionError;

      const householdValidation = validateHouseholdSize(formData.householdSize);
      if (householdValidation.error) newErrors.householdSize = householdValidation.error;
      if (householdValidation.warning) newWarnings.householdSize = householdValidation.warning;
    }

    if (step === 2) {
      const transitValidation = validatePublicTransit(formData.publicTransitHours);
      if (transitValidation.error) newErrors.publicTransitHours = transitValidation.error;
      if (transitValidation.warning) newWarnings.publicTransitHours = transitValidation.warning;

      const bikingError = validateBikingDays(formData.bikingWalkingDays);
      if (bikingError) newErrors.bikingWalkingDays = bikingError;

      const flightsValidation = validateFlights(formData.flightsPerYear);
      if (flightsValidation.error) newErrors.flightsPerYear = flightsValidation.error;
      if (flightsValidation.warning) newWarnings.flightsPerYear = flightsValidation.warning;
    }

    if (step === 3) {
      const electricityValidation = validateElectricity(formData.monthlyElectricity);
      if (electricityValidation.error) newErrors.monthlyElectricity = electricityValidation.error;
      if (electricityValidation.warning) newWarnings.monthlyElectricity = electricityValidation.warning;
    }

    if (step === 4) {
      if (formData.dietType === 'omnivore' || formData.dietType === 'pescatarian') {
        const beefValidation = validateBeefMeals(formData.beefMealsPerWeek);
        if (beefValidation.error) newErrors.beefMealsPerWeek = beefValidation.error;
        if (beefValidation.warning) newWarnings.beefMealsPerWeek = beefValidation.warning;
      }

      if (formData.dietType !== 'vegan') {
        const dairyError = validateDairy(formData.dairyServingsPerDay);
        if (dairyError) newErrors.dairyServingsPerDay = dairyError;
      }
    }

    setErrors(newErrors);
    setWarnings(newWarnings);
    return Object.keys(newErrors).length === 0;
  };

  const handleNext = () => {
    if (step < totalSteps) {
      if (validateCurrentStep()) {
        setStep(step + 1);
      }
    } else {
      const profile: UserProfile = {
        id: crypto.randomUUID(),
        name: capitalizeName(formData.name),
        location: {
          country: formData.country,
          region: formData.region.trim(),
        },
        age: formData.age,
        transportation: {
          carType: formData.carType,
          monthlyKm: formData.monthlyKm,
          publicTransitHours: formData.publicTransitHours,
          bikingWalkingDays: formData.bikingWalkingDays,
          flightsPerYear: formData.flightsPerYear,
        },
        homeEnergy: {
          monthlyElectricity: formData.monthlyElectricity,
          fuelType: formData.fuelType,
          heatingSource: formData.heatingSource,
        },
        diet: {
          type: formData.dietType,
          beefMealsPerWeek: formData.beefMealsPerWeek,
          dairyServingsPerDay: formData.dairyServingsPerDay,
        },
        householdSize: formData.householdSize,
        createdAt: new Date().toISOString(),
      };
      onComplete(profile);
    }
  };

  const handleBack = () => {
    if (step > 1) {
      setStep(step - 1);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-[#E8F5E9] via-[#F1F8E9] to-[#E8F5E9] flex items-center justify-center p-4">
      <div className="bg-white/90 backdrop-blur-sm rounded-3xl shadow-2xl max-w-2xl w-full p-8 animate-scale-in">
        <div className="mb-8">
          <div className="flex justify-between items-center mb-4">
            <h1 className="text-[#1B5E20]">Welcome to Carbon Tracker</h1>
            <span className="text-sm text-[#424242]">Step {step} of {totalSteps}</span>
          </div>
          <div className="w-full bg-gray-200 rounded-full h-3">
            <div 
              className="bg-gradient-to-r from-[#A8E063] to-[#56AB2F] h-3 rounded-full transition-all duration-500 shadow-sm"
              style={{ width: `${(step / totalSteps) * 100}%` }}
            />
          </div>
        </div>

        {step === 1 && (
          <div className="space-y-6">
            <h2>Basic Information</h2>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Your Name</label>
              <input
                type="text"
                value={formData.name}
                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                placeholder="Enter your name"
              />
              {errors.name && <p className="text-sm text-red-500 mt-1"><AlertCircle className="w-4 h-4 inline-block mr-1" /> {errors.name}</p>}
            </div>
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm text-gray-700 mb-2">Country</label>
                <select
                  value={formData.country}
                  onChange={(e) => setFormData({ ...formData, country: e.target.value })}
                  className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                >
                  <option value="">Select a country</option>
                  {countries.map(country => (
                    <option key={country} value={country}>{country}</option>
                  ))}
                </select>
                {errors.country && <p className="text-sm text-red-500 mt-1"><AlertCircle className="w-4 h-4 inline-block mr-1" /> {errors.country}</p>}
              </div>
              <div>
                <label className="block text-sm text-gray-700 mb-2">Region/State</label>
                <input
                  type="text"
                  value={formData.region}
                  onChange={(e) => setFormData({ ...formData, region: e.target.value })}
                  className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                  placeholder="e.g., California"
                />
                {errors.region && <p className="text-sm text-red-500 mt-1"><AlertCircle className="w-4 h-4 inline-block mr-1" /> {errors.region}</p>}
              </div>
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Age: {formData.age}</label>
              <input
                type="range"
                min="18"
                max="100"
                value={formData.age}
                onChange={(e) => setFormData({ ...formData, age: parseInt(e.target.value) })}
                className="w-full"
              />
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Household Size</label>
              <input
                type="number"
                min="1"
                max="10"
                value={formData.householdSize}
                onChange={(e) => setFormData({ ...formData, householdSize: parseInt(e.target.value) || 1 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
              {warnings.householdSize && <p className="text-sm text-orange-500 mt-1"><AlertTriangle className="w-4 h-4 inline-block mr-1" /> {warnings.householdSize}</p>}
            </div>
          </div>
        )}

        {step === 2 && (
          <div className="space-y-6">
            <h2>Transportation</h2>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Car Type</label>
              <select
                value={formData.carType}
                onChange={(e) => setFormData({ ...formData, carType: e.target.value as any })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="none">No car</option>
                <option value="electric">Electric</option>
                <option value="hybrid">Hybrid</option>
                <option value="petrol">Petrol/Gasoline</option>
                <option value="diesel">Diesel</option>
              </select>
            </div>
            {formData.carType !== 'none' && (
              <div>
                <label className="block text-sm text-gray-700 mb-2">Monthly Kilometers Driven</label>
                <input
                  type="number"
                  value={formData.monthlyKm}
                  onChange={(e) => setFormData({ ...formData, monthlyKm: parseInt(e.target.value) || 0 })}
                  className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                  placeholder="e.g., 800"
                />
              </div>
            )}
            <div>
              <label className="block text-sm text-gray-700 mb-2">Public Transit Hours per Week</label>
              <input
                type="number"
                value={formData.publicTransitHours}
                onChange={(e) => setFormData({ ...formData, publicTransitHours: parseInt(e.target.value) || 0 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                placeholder="e.g., 5"
              />
              {warnings.publicTransitHours && <p className="text-sm text-orange-500 mt-1"><AlertTriangle className="w-4 h-4 inline-block mr-1" /> {warnings.publicTransitHours}</p>}
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Days per Week Walking/Biking</label>
              <input
                type="number"
                min="0"
                max="7"
                value={formData.bikingWalkingDays}
                onChange={(e) => setFormData({ ...formData, bikingWalkingDays: parseInt(e.target.value) || 0 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              />
              {errors.bikingWalkingDays && <p className="text-sm text-red-500 mt-1"><AlertCircle className="w-4 h-4 inline-block mr-1" /> {errors.bikingWalkingDays}</p>}
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Flights per Year</label>
              <input
                type="number"
                value={formData.flightsPerYear}
                onChange={(e) => setFormData({ ...formData, flightsPerYear: parseInt(e.target.value) || 0 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                placeholder="e.g., 2"
              />
              {warnings.flightsPerYear && <p className="text-sm text-orange-500 mt-1"><AlertTriangle className="w-4 h-4 inline-block mr-1" /> {warnings.flightsPerYear}</p>}
            </div>
          </div>
        )}

        {step === 3 && (
          <div className="space-y-6">
            <h2>Home Energy</h2>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Monthly Electricity Consumption (kWh)</label>
              <input
                type="number"
                value={formData.monthlyElectricity}
                onChange={(e) => setFormData({ ...formData, monthlyElectricity: parseInt(e.target.value) || 0 })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                placeholder="e.g., 300"
              />
              <p className="text-xs text-gray-500 mt-1">Check your utility bill or estimate based on your home size</p>
              {warnings.monthlyElectricity && <p className="text-sm text-orange-500 mt-1"><AlertTriangle className="w-4 h-4 inline-block mr-1" /> {warnings.monthlyElectricity}</p>}
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Primary Fuel Type</label>
              <select
                value={formData.fuelType}
                onChange={(e) => setFormData({ ...formData, fuelType: e.target.value as any })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="electricity">Electricity</option>
                <option value="gas">Natural Gas</option>
                <option value="oil">Oil</option>
                <option value="renewable">Renewable Energy</option>
              </select>
            </div>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Heating Source</label>
              <select
                value={formData.heatingSource}
                onChange={(e) => setFormData({ ...formData, heatingSource: e.target.value as any })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="electric">Electric</option>
                <option value="gas">Natural Gas</option>
                <option value="oil">Oil</option>
                <option value="heat-pump">Heat Pump</option>
                <option value="renewable">Renewable</option>
              </select>
            </div>
          </div>
        )}

        {step === 4 && (
          <div className="space-y-6">
            <h2>Dietary Habits</h2>
            <div>
              <label className="block text-sm text-gray-700 mb-2">Diet Type</label>
              <select
                value={formData.dietType}
                onChange={(e) => setFormData({ ...formData, dietType: e.target.value as any })}
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
              >
                <option value="omnivore">Omnivore (eat everything)</option>
                <option value="pescatarian">Pescatarian (fish but no meat)</option>
                <option value="vegetarian">Vegetarian (no meat/fish)</option>
                <option value="vegan">Vegan (no animal products)</option>
              </select>
            </div>
            {(formData.dietType === 'omnivore' || formData.dietType === 'pescatarian') && (
              <div>
                <label className="block text-sm text-gray-700 mb-2">Beef Meals per Week</label>
                <input
                  type="number"
                  min="0"
                  max="21"
                  value={formData.beefMealsPerWeek}
                  onChange={(e) => setFormData({ ...formData, beefMealsPerWeek: parseInt(e.target.value) || 0 })}
                  className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                />
                {warnings.beefMealsPerWeek && <p className="text-sm text-orange-500 mt-1"><AlertTriangle className="w-4 h-4 inline-block mr-1" /> {warnings.beefMealsPerWeek}</p>}
              </div>
            )}
            {formData.dietType !== 'vegan' && (
              <div>
                <label className="block text-sm text-gray-700 mb-2">Dairy Servings per Day</label>
                <input
                  type="number"
                  min="0"
                  max="10"
                  value={formData.dairyServingsPerDay}
                  onChange={(e) => setFormData({ ...formData, dairyServingsPerDay: parseInt(e.target.value) || 0 })}
                  className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-green-500 focus:border-transparent"
                />
                <p className="text-xs text-gray-500 mt-1">Includes milk, cheese, yogurt, etc.</p>
                {errors.dairyServingsPerDay && <p className="text-sm text-red-500 mt-1"><AlertCircle className="w-4 h-4 inline-block mr-1" /> {errors.dairyServingsPerDay}</p>}
              </div>
            )}
          </div>
        )}

        {step === 5 && (
          <div className="space-y-6 text-center">
            <div className="text-6xl mb-4">🌍</div>
            <h2>You&apos;re All Set!</h2>
            <p className="text-gray-600">
              We&apos;ll now calculate your carbon footprint and provide personalized recommendations to help you reduce your environmental impact.
            </p>
            <div className="bg-green-50 border border-green-200 rounded-lg p-4">
              <p className="text-sm text-green-800">
                Remember: Small changes can make a big difference. Track your progress regularly and celebrate your achievements!
              </p>
            </div>
          </div>
        )}

        <div className="flex justify-between mt-8">
          <button
            onClick={handleBack}
            disabled={step === 1}
            className="px-6 py-3 border-2 border-[#A8E063] text-[#1B5E20] rounded-2xl hover:bg-[#E8F5E9] disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2 transition-all hover-lift"
          >
            <ChevronLeft className="w-4 h-4" />
            Back
          </button>
          <button
            onClick={handleNext}
            disabled={step === 1 && !formData.name}
            className="px-6 py-3 bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white rounded-2xl hover:shadow-lg disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2 transition-all hover-lift"
          >
            {step === totalSteps ? 'Complete' : 'Next'}
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>
      </div>
    </div>
  );
}