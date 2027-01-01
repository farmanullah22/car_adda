export interface AuthUser {
  _id: string;
  fullName: string;
  email: string;
  phone: string;
  role: string;
  city: string;
}

export interface ChartPoint {
  label: string;
  revenue: number;
  expenses: number;
  profit?: number;
}

export interface AddaComparisonRow {
  addaId: string;
  name: string;
  code: string;
  city: string;
  status: string;
  revenuePkr: number;
  expensesPkr: number;
  netProfitPkr: number;
  bookingsCount: number;
  vehiclesCount: number;
}

export interface OverviewResponse {
  currency: string;
  kpis: {
    totalAddas: number;
    activeAddas: number;
    totalManagers: number;
    totalMonshis: number;
    totalDrivers: number;
    pendingStaffApprovals: number;
    pendingVehicleApprovals: number;
    totalVehicles: number;
    totalBusStands: number;
    totalBookings: number;
    totalRevenuePkr: number;
    totalExpensesPkr: number;
    netProfitPkr: number;
  };
  analytics: {
    dailyRevenue: ChartPoint[];
    weeklyRevenue: ChartPoint[];
    monthlyRevenue: ChartPoint[];
    yearlyRevenue: ChartPoint[];
    addaComparison: AddaComparisonRow[];
    bookingStats: {
      totalBookings: number;
      paidBusCount: number;
      pendingBusCount: number;
      cancelledCount: number;
      paidCarCount: number;
    };
  };
  recentActivities: ActivityItem[];
}

export interface AddaRow {
  _id: string;
  name: string;
  code: string;
  location: string;
  city: string;
  contactNumber: string;
  address: string;
  status: 'active' | 'inactive';
  registrationDate: string;
  createdAt: string;
  standsCount?: number;
  managersCount?: number;
  managerNames?: string[];
  monshisCount?: number;
  driversCount?: number;
  vehiclesCount?: number;
  revenuePkr?: number;
  expensesPkr?: number;
  netProfitPkr?: number;
}

export interface StandRow {
  _id: string;
  name: string;
  code: string;
  location: string;
  description: string;
  status: 'active' | 'inactive';
  monshisCount?: number;
  driversCount?: number;
  vehiclesCount?: number;
  activeQueuesCount?: number;
  revenuePkr?: number;
  expensesPkr?: number;
  netProfitPkr?: number;
}

export interface StaffRow {
  _id: string;
  fullName: string;
  email: string;
  phone: string;
  role: 'manager' | 'monshi' | 'driver';
  approvalStatus: 'approved' | 'pending' | 'rejected';
  isActive: boolean;
  assignedVehicle?: string;
  licenseNumber?: string;
  createdAt: string;
  adda?: { _id: string; name: string; code: string; city?: string } | null;
  stand?: { _id: string; name: string; code: string } | null;
}

export interface VehicleRow {
  _id: string;
  name: string;
  registrationNumber: string;
  busType: string;
  vehicleModel?: string;
  totalSeats: number;
  approvalStatus: 'approved' | 'pending' | 'rejected';
  adda?: { _id: string; name: string; code: string } | null;
  stand?: { _id: string; name: string; code: string } | null;
  ownerDriver?: { _id: string; fullName: string; phone: string } | null;
}

export interface ActivityItem {
  _id: string;
  actorName: string;
  actorRole: string;
  action: string;
  summary: string;
  createdAt: string;
  adda?: { _id: string; name: string; code: string } | null;
  stand?: { _id: string; name: string; code: string } | null;
}

export interface ChatContact {
  _id: string;
  fullName: string;
  role: string;
  email: string;
  phone: string;
  adda?: { _id: string; name: string; code: string; city: string } | null;
  online: boolean;
  lastMessage: string;
  lastMessageAt: string | null;
  unreadCount: number;
}

export interface ChatMsg {
  _id: string;
  sender: string;
  recipient: string;
  text: string;
  isRead: boolean;
  createdAt: string;
}
