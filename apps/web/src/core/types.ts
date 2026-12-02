// Sözleşme v0.2.0 türleri (shared/schemas/sonar.schema.json ile birebir).
export type RoomType =
  | 'reception' | 'openOffice' | 'executive' | 'meeting' | 'lounge'
  | 'training' | 'rnd' | 'controlCenter' | 'server' | 'other';
export type StaffKind = 'human' | 'ai';
export type StaffStatus = 'idle' | 'working' | 'waiting' | 'error';
export type AppLevel = 'launch' | 'summary' | 'action';

export interface Company { id: string; name: string; createdAt?: string }
export interface Floor { id: string; name: string; order: number; plateCols: number; plateRows: number }
export interface Department {
  id: string; name: string; floorId: string; order: number; cols: number; rows: number;
  managerId?: string; description?: string;
}
export interface Room {
  id: string; name: string; type: RoomType; floorId: string; order: number; cols: number; rows: number;
}
export interface Staff {
  id: string; name: string; kind: StaffKind; title?: string; departmentId: string; roomId?: string;
  status: StaffStatus; provider?: string; model?: string; tools?: string[]; permissions?: string[];
}
export interface AppLink {
  id: string; name: string; departmentId: string; level: AppLevel;
  launchUrl?: string; summaryEndpoint?: string; requiresApproval?: boolean;
}
export interface Approval {
  id: string; kind: 'financial' | 'delete' | 'criticalSetting' | 'externalSend' | 'productionChange' | 'other';
  status: 'pending' | 'approved' | 'rejected'; requestedBy: string; summary?: string;
  createdAt: string; decidedAt?: string;
}

export interface SonarData {
  schemaVersion: '0.2.0';
  company: Company;
  floors: Floor[];
  departments: Department[];
  rooms: Room[];
  staff: Staff[];
  appLinks: AppLink[];
  approvals: Approval[];
}

export type Collection = 'floors' | 'departments' | 'rooms' | 'staff' | 'appLinks' | 'approvals';

export const emptyData = (): SonarData => ({
  schemaVersion: '0.2.0',
  company: { id: 'sirket', name: 'SONAR' },
  floors: [], departments: [], rooms: [], staff: [], appLinks: [], approvals: [],
});
