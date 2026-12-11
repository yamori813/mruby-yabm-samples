#
# bcmbm-mruby mruby script
#
# Weather Station used by MPL115A2, SHT30, BH1750, ENS160 on WCA-G
# use i2c/bh1750_c.rb i2c/mpl115_c.rb i2c/sht3x_c.rb i2c/ens160_c.rb i2c/sub_whr_g.rb

LED10 = (1 << 6) # green
LED2 = (1 << 2)
LED6 = (1 << 1)
LED11 = (1 << 7) # red

MEASINTERVAL = 60
MEASCOUNT = 3

# utility function

def pointstr(p, c)
  if p == 0
    "0.#{'0' * c}"
  elsif p.abs < 10**c
    l = c - p.abs.to_s.length + 1
    s = p.to_s.insert(p < 0 ? 1 : 0, '0' * l)
    s.insert(-1 - c, '.')
  else
    p.to_s.insert(-1 - c, '.')
  end
end

begin
  # start processing

  yabm = YABM.new

  yabm.print "Hello oumon wather station\r\n"

  # yabm.netstartdhcp

  addr = '10.10.10.25'
  mask = '255.255.255.0'
  gw = '10.10.10.18'
  dns = '10.10.10.18'

  oumon = '10.10.10.18'

  yabm.netstart(addr, mask, gw, dns)

  yabm.print '1'
  yabm.i2cinit(SCL, SDA, 2)

  yabm.print '2'
  sht = SHT3x.new yabm

  yabm.print '3'
  mpl = MPL115.new yabm

  yabm.print '4'
  bh = BH1750.new yabm

  yabm.print '5'
  aht = AHT21.new yabm

  yabm.print '6'
  ens = ENS160.new yabm

  bh.setMTreg(254)
  bh.setMeasurement(BH1750::ONE_TIME_HIGH_RES_MODE_2)

  count = 0

  tsum = 0
  hsum = 0
  psum = 0
  lxsum = 0
  aqimax = 0
  tvocsum = 0
  eco2sum = 0

  SimpleHttp.new('http', oumon, 80).request('GET', '/cgi/reboot.cgi', { 'User-Agent' => 'test-agent' })
  yabm.print 'x'

  yabm.watchdogstart(80)

  loop do
    reg = yabm.gpiogetdat
    if count == MEASCOUNT - 1
      yabm.gpiosetdat(reg & ~LED11)
    else
      yabm.gpiosetdat(reg & ~LED10)
    end

    th = sht.getCelsiusAndHumidity
    p = mpl.readPressure
    lx = bh.getLightLevel
    trh = aht.sensorRead
    if trh.nil?
      gas = nil
    else
      ens.setTempRh trh[0], trh[1]
      gas = ens.getData
    end

    if !th.nil? && !p.nil? && !lx.nil? && !gas.nil?
      yabm.print "#{count} #{pointstr(th[0], 2)} #{pointstr(th[1], 2)} "
      tsum += th[0]
      hsum += th[1]

      yabm.print "#{pointstr(p, 2)} "
      psum += p

      yabm.print "#{pointstr(lx, 2)} "
      lxsum += lx

      yabm.print "#{gas[0]} #{gas[1]} #{gas[2]} "
      aqimax = gas[0] if gas[0] > aqimax
      tvocsum += gas[1]
      eco2sum += gas[2]

      yabm.print "\r\n"

      if count == MEASCOUNT - 1
        t = tsum / MEASCOUNT
        h = hsum / MEASCOUNT
        p = psum / MEASCOUNT
        lx = lxsum / MEASCOUNT
        tv = tvocsum / MEASCOUNT
        ec = eco2sum / MEASCOUNT
        para = "&field1=#{pointstr(t, 2)}"
        para += "&field2=#{pointstr(h, 2)}"
        para += "&field3=#{pointstr(p, 2)}"
        para += "&field4=#{pointstr(lx, 2)}"
        para += "&field5=#{aqimax}"
        para += "&field6=#{tv}"
        para += "&field7=#{ec}"
        SimpleHttp.new('http', oumon, 80).request('GET', "/cgi/wsupdate.cgi?#{para}",
                                                  { 'User-Agent' => 'test-agent' })

        count = 0

        tsum = 0
        hsum = 0
        psum = 0
        lxsum = 0
        aqimax = 0
        tvocsum = 0
        eco2sum = 0

        reg = yabm.gpiogetdat
        yabm.gpiosetdat(reg | LED11)
      else
        reg = yabm.gpiogetdat
        yabm.gpiosetdat(reg | LED10)
        count += 1
      end
    end

    yabm.watchdogreset

    sleep MEASINTERVAL
  end
rescue StandardError => e
  yabm.print e.to_s
end
