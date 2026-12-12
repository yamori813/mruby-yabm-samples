begin
  yabm = YABM.new

  yabm.netstartdhcp

  yabm.print "Hello Bear Metal mruby on YABM\r\n"

  count = 1

  yabm.print "#{yabm.getaddress}\r\n"

  # sync date by ntp use https X.509
  ntpaddr = yabm.lookup('ntp.nict.jp')
  yabm.sntp(ntpaddr)

  loop do
    yabm.print "simple https #{count}\r\n"

    s = SimpleHttp.new('https', 'httpbin.org', 443)
    if s
      res = s.request('GET', '/ip', { 'User-Agent' => 'test-agent' })
      if res.status.to_s == ''
        yabm.print "ERROR\r\n"
      else
        yabm.print "GET done #{res.status}\r\n"
      end
    else
      yabm.print "SimpleHttp error\r\n"
    end

    count += 1

    sleep 10
  end
rescue StandardError => e
  yabm.print e.to_s
end
