ruby_block 'prime kafka' do
  block do
    cmd = '/opt/kafka/bin/kafka-topics.sh --list --bootstrap-server 127.0.0.1:9092'
    30.times do
      unless shell_out(cmd).stdout.match(/^nodes$/)
        shell_out('/opt/opennms/bin/send-event.pl --nodeid 1 --interface 127.0.0.1  uei.opennms.org/test').stdout
        sleep 10
      end
    end
  end
end
