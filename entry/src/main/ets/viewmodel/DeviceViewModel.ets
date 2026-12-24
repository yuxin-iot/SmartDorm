// entry/src/main/ets/viewmodel/DeviceViewModel.ets
import { Device, DeviceType, RoomSnapshot } from '../model/Device';
import { CondField } from '../model/Rule';
import { DeviceContext } from '../service/RuleEngine';

@Observed
export class DeviceViewModel implements DeviceContext {
  devices: Device[] = [
    { id: 'D-01', roomId: 'R1', name: '吸顶灯', type: DeviceType.LIGHT, power: true, value: 60, powerW: 12 },
    { id: 'D-02', roomId: 'R1', name: '空调', type: DeviceType.AC, power: false, value: 26, powerW: 1100 },
    { id: 'D-03', roomId: 'R1', name: '窗帘', type: DeviceType.CURTAIN, power: true, value: 30, powerW: 0 },
    { id: 'D-04', roomId: 'R1', name: '加湿器', type: DeviceType.HUMIDIFIER, power: false, value: 60, powerW: 25 }
  ];

  room: RoomSnapshot = { roomId: 'R1', temp: 26.4, humi: 58, lux: 620, presence: true };

  read(deviceId: string, field: CondField): number | undefined {
    if (field === CondField.TEMP) {
      return this.room.temp;
    }
    if (field === CondField.HUMI) {
      return this.room.humi;
    }
    if (field === CondField.LUX) {
      return this.room.lux;
    }
    if (field === CondField.PRESENCE) {
      return this.room.presence ? 1 : 0;
    }
    const d: Device | undefined = this.devices.find((x: Device) => x.id === deviceId);
    return d === undefined ? undefined : d.value;
  }

  setValue(deviceId: string, value: number): void {
    const d: Device | undefined = this.devices.find((x: Device) => x.id === deviceId);
    if (d === undefined) {
      return;
    }
    d.value = Math.round(value * 10) / 10;
    d.power = true;
  }

  toggle(deviceId: string): void {
    const d: Device | undefined = this.devices.find((x: Device) => x.id === deviceId);
    if (d === undefined) {
      return;
    }
    d.power = !d.power;
  }

  notify(title: string, content: string): void {
    console.info(`[notify] ${title} - ${content}`);
  }

  hour(): number {
    return new Date().getHours();
  }
}
