require 'net/http'
require 'json'
require 'uri'
require 'date'
require 'resolv'

class BXTAuth
    API_URL = "https://bxthub.com/bxt-auth/api/1.2/"
    AppInitalized = "no"
    SessionID = "none"
    Name = "" 
    OwnerID = "" 
    Secret = "" 
    Version = ""

    AppInfo = {
        NumUsers: 0,
        NumOnlineUsers: 0,
        NumKeys: 0,
        CustomerPanelLink: "none",
    }

    User_data = {
        username: "",
        ip: "",
        hwid: "",
        createdate: "",
        lastlogin: "",
        subscriptions: []
    }

    ## for future
    Response = {
        success: false,
        message: "",
    }

    def Api(name, ownerid, secret, version)
        if name == "" || ownerid == "" || secret == "" || version == ""
            puts "Error: Application not setupped correctly"
            exit(0)
        end

        Name.replace name
        OwnerID.replace ownerid
        Secret.replace secret
        Version.replace version
    end
  
    def ResolveCloudflareDns(host)
        @cf_dns_cache ||= {}
        return @cf_dns_cache[host] if @cf_dns_cache[host]
        begin
            resolver = Resolv::DNS.new(nameserver: ['1.1.1.1', '1.0.0.1'])
            ip = resolver.getaddress(host).to_s
            @cf_dns_cache[host] = ip
            return ip
        rescue StandardError
            return nil
        end
    end

    def DoRequest(url_str)
        uri = URI(url_str)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = (uri.scheme == 'https')
        http.open_timeout = 10
        http.read_timeout = 15
        cf_ip = ResolveCloudflareDns(uri.host)
        http.ipaddr = cf_ip if cf_ip && http.respond_to?(:ipaddr=)
        req = Net::HTTP::Get.new(uri)
        req['User-Agent'] = 'BXTAuth'
        http.request(req).body
    end

    def Init()
        res = DoRequest(API_URL + "?type=init&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&ver=" + URI.encode_www_form_component(Version))

        if res == "BXTAuth_Invalid"
            puts "Error: Application not found"
            exit(0)
        end

        resp = JSON.parse(res)

        if resp["success"] == true
            AppInitalized.replace "yes"
            SessionID.replace resp["sessionid"]
            AppInfo.replace resp["appinfo"]
            return true
        else
            puts "Error: " + resp["message"]
            exit(0)
        end
    end

    def Login(username, password)
        CheckInit()
        hwid = GetHwid()

        res = DoRequest("https://bxthub.com/bxt-auth/api/1.2/?type=login&username=" + username + "&pass=" + password +"&name=" + Name + "&ownerid=" + OwnerID + "&sessionid=" + SessionID + "&hwid=" + hwid)
        
        resp = JSON.parse(res)

        if resp["success"] == true
            Load_UserData(resp["info"])
        else
            puts "Error: " + resp["message"]
            exit(0)
        end
    end

    def Register(username, password, key)
        CheckInit()
        hwid = GetHwid()

        res = DoRequest("https://bxthub.com/bxt-auth/api/1.2/?type=register&username=" + username + "&pass=" + password + "&key=" + key + "&name=" + Name + "&ownerid=" + OwnerID + "&sessionid=" + SessionID + "&hwid=" + hwid)
        
        resp = JSON.parse(res)

        if resp["success"] == true
            Load_UserData(resp["info"])
        else
            puts "Error: " + resp["message"]
            exit(0)
        end
    end

    def Upgrade(username, key)
        CheckInit()
        hwid = GetHwid()

        res = DoRequest("https://bxthub.com/bxt-auth/api/1.2/?type=upgrade&username=" + username + "&key=" + key + "&name=" + Name + "&ownerid=" + OwnerID + "&sessionid=" + SessionID + "&hwid=" + hwid)
        
        resp = JSON.parse(res)

        if resp["success"] == true
            puts "Successfully upgraded!"
            exit(0)
        else
            puts "Error: " + resp["message"]
            exit(0)
        end
    end

    def License(key)
        CheckInit()
        hwid = GetHwid()

        res = DoRequest("https://bxthub.com/bxt-auth/api/1.2/?type=license&key=" + key + "&name=" + Name + "&ownerid=" + OwnerID + "&sessionid=" + SessionID + "&hwid=" + hwid)
        
        resp = JSON.parse(res)

        if resp["success"] == true
            Load_UserData(resp["info"])
        else
            puts "Error: " + resp["message"]
            exit(0)
        end
    end

    def var(varname)
        CheckInit()
        res = DoRequest(API_URL + "?type=var&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()) + "&varid=" + URI.encode_www_form_component(varname))

        resp = JSON.parse(res)

        if resp["success"] == true
            return resp["message"]
        else
            return ""
        end
    end

    def setvar(varname, value) 
        CheckInit()

        res = DoRequest(API_URL + "?type=setvar&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()) + "&var=" + URI.encode_www_form_component(varname) + "&data=" + URI.encode_www_form_component(value))

        resp = JSON.parse(res)

        if resp["success"] == true
            return true
        else
            return false
        end
    end

    def getvar(varname)
        CheckInit()

        res = DoRequest(API_URL + "?type=getvar&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()) + "&var=" + URI.encode_www_form_component(varname))

        resp = JSON.parse(res)

        if resp["success"] == true
            return resp["message"]
        else
            return ""
        end
    end

    def check()
        CheckInit()

        res = DoRequest(API_URL + "?type=check&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()))

        resp = JSON.parse(res)

        if resp["success"] == true
            return true
        else
            return false
        end
    end

    def checkBlacklist()
        CheckInit()

        res = DoRequest(API_URL + "?type=checkblacklist&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()))

        resp = JSON.parse(res)

        if resp["success"] == true
            return true
        else
            return false
        end
    end

    def log(message) 
        CheckInit()

        pcName = ENV["USERNAME"] || ENV["COMPUTERNAME"] || "Unknown"

        res = DoRequest(API_URL + "?type=log&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&hwid=" + URI.encode_www_form_component(GetHwid()) + "&message=" + URI.encode_www_form_component(message) + "&pcuser=" + URI.encode_www_form_component(pcName))
        return true if res.nil? || res.strip.empty?

        resp = JSON.parse(res)

        if resp["success"] == true
            return true
        else
            return false
        end
    end

    def webhook(webid, params) 
        CheckInit()

        res = DoRequest(API_URL + "?type=webhook&name=" + URI.encode_www_form_component(Name) + "&ownerid=" + URI.encode_www_form_component(OwnerID) + "&sessionid=" + URI.encode_www_form_component(SessionID) + "&webid=" + URI.encode_www_form_component(webid) + "&params=" + URI.encode_www_form_component(params))

        resp = JSON.parse(res)

        if resp["success"] == true
            return resp["message"]
        else
            return false
        end
    end

    def CheckInit()
        if AppInitalized == "no"
            puts "Please initialize the API first, before using commands: BXTAuth.new.Init"
            exit(0)
        end
    end

    def Load_UserData(json)
        User_data.replace json
    end

    def UnixToDate(unix)
        return DateTime.strptime(unix,'%s').strftime("%d-%M-%Y %H:%m:%S")
    end

    def ClearConsole()
        system('cls')
    end

    def GetHwid()
        res = RunCMD("wmic useraccount where name='%username%' get sid /value")
        res = res.gsub("0000-","")
        res = res.gsub(":","")
        res = res.gsub("\n","")
        res = res.gsub(" ","")
        res = res.gsub("SID=","")

        res = res.chomp
        return res
    end

    def RunCMD(cmd)
        res=""
        begin
          res=`#{cmd}`
        rescue Exception => e
          res="SID=UNKNOWN"
        end
        res
    end

end
