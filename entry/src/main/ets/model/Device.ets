export enum DeviceType {
  LIGHT = 'light',
  AC = 'ac',
  CURTAIN = 'curtain',
  HUMIDIFIER = 'humidifier'
}
export interface Device {
  id: string;
  roomId: string;
  name: string;
  type: DeviceType;
  power: boolean;
  value: number;
  powerW: number;
}
export interface RoomSnapshot {
  roomId: string;
  temp: number;
  humi: number;
  lux: number;
  presence: boolean;
}
