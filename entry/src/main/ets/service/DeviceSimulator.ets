// entry/src/main/ets/service/DeviceSimulator.ets
import { Device, DeviceType, RoomSnapshot } from '../model/Device';
import { OUTDOOR_TEMP } from '../common/Constants';

export class DeviceSimulator {
  private rnd: () => number;

  constructor(rnd?: () => number) {
    this.rnd = rnd ?? Math.random;   // 随机源可注入，测试时传固定序列
  }

  /** 推进一步环境：空调拉向设定值，停机时向室外温度漂 */
  tick(devices: Device[], room: RoomSnapshot): RoomSnapshot {
    const ac: Device | undefined =
      devices.find((d: Device) => d.type === DeviceType.AC && d.power);
    const humid: Device | undefined =
      devices.find((d: Device) => d.type === DeviceType.HUMIDIFIER && d.power);
    const curtain: Device | undefined =
      devices.find((d: Device) => d.type === DeviceType.CURTAIN);

    const target: number = ac ? ac.value : OUTDOOR_TEMP;
    const step: number = ac ? 0.12 : 0.03;
    room.temp += (target - room.temp) * step + (this.rnd() - 0.5) * 0.15;
    room.temp = Math.min(38, Math.max(12, room.temp));

    const humiTarget: number = humid ? 62 : 48;
    room.humi += (humiTarget - room.humi) * 0.04 + (this.rnd() - 0.5) * 1.2;
    room.humi = Math.min(90, Math.max(25, room.humi));

    if (curtain !== undefined) {
      room.lux = 40 + curtain.value * 9.2;    // 开合度映射到光照
    }
    room.presence = this.rnd() > 0.25;        // 宿舍里有人概率约 75%
    return room;
  }
}
