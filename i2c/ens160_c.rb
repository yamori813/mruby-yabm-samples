#
# mruby on YABM script
#

class ENS160
  ENS160ADDR = 0x53

  PART_ID = 0x00
  OPMODE = 0x10
  OPMODE_IDLE = 0x01
  OPMODE_STANDERD = 0x02
  TEMP_IN = 0x13
  RH_IN = 0x15
  DATA_STATUS = 0x20
  DATA_AQI = 0x21
  DATA_TVOC = 0x22
  DATA_ECO2 = 0x24
  DATA_T = 0x30
  DATA_RH = 0x32

  def initialize(yabm)
    @y = yabm
    @y.i2cwrite(ENS160ADDR, [OPMODE, OPMODE_IDLE])
    # wait for Normal operation at Status
    usleep 100_000 while @y.i2cread(ENS160ADDR, 1, [DATA_STATUS]) & 0x0c != 0
  end

  def id
    arr = @y.i2cread(ENS160ADDR, 2, [PART_ID])
    (arr[1] << 8) | arr[0]
  end

  def setTempRh(t, rh)
    val = ((((t * 1000) + 273_150) * 64) + 500) / 1000
    @y.i2cwrite(ENS160ADDR, [TEMP_IN, val & 0xff, val >> 8])
    val = rh * 512
    @y.i2cwrite(ENS160ADDR, [RH_IN, val & 0xff, val >> 8])
  end

  def getData
    arr = @y.i2cread(ENS160ADDR, 2, [DATA_T])
    return if arr.nil?

    t = (arr[1] << 8) | arr[0]
    arr = @y.i2cread(ENS160ADDR, 2, [DATA_RH])
    return if arr.nil?

    rh = (arr[1] << 8) | arr[0]

    @y.i2cwrite(ENS160ADDR, [OPMODE, OPMODE_STANDERD])
    sleep 10 while @y.i2cread(ENS160ADDR, 1, [DATA_STATUS]) & 0x02 == 0
    aqi = @y.i2cread(ENS160ADDR, 1, [DATA_AQI])
    tarr = @y.i2cread(ENS160ADDR, 2, [DATA_TVOC])
    earr = @y.i2cread(ENS160ADDR, 2, [DATA_ECO2])
    @y.i2cwrite(ENS160ADDR, [OPMODE, OPMODE_IDLE])
    return unless !aqi.nil? && !tarr.nil? && !earr.nil?

    tvoc = (tarr[1] << 8) | tarr[0]
    eco2 = (earr[1] << 8) | earr[0]
    [aqi, tvoc, eco2, t, rh]
  end
end
