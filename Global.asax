<%@ Application Language="C#" %>
<%@ Import Namespace="System.IO" %>
<script runat="server">
    void Application_BeginRequest(object sender, EventArgs e)
    {
        HttpResponse response = HttpContext.Current.Response;
        HttpRequest request = HttpContext.Current.Request;

        // Baseline browser-side protections. HSTS is emitted only after HTTPS
        // is active, so HTTP-only deployments are not accidentally locked out.
        response.Headers.Set("X-Frame-Options", "DENY");
        response.Headers.Set("X-Content-Type-Options", "nosniff");
        response.Headers.Set("Referrer-Policy", "strict-origin-when-cross-origin");
        response.Headers.Set("Permissions-Policy", "camera=(), microphone=(), geolocation=()");
        response.Headers.Set("X-XSS-Protection", "0");

        if (request.IsSecureConnection)
            response.Headers.Set("Strict-Transport-Security", "max-age=31536000");

        // TRACE and TRACK are not used by this Web Forms application.
        string method = request.HttpMethod;
        if (string.Equals(method, "TRACE", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(method, "TRACK", StringComparison.OrdinalIgnoreCase))
        {
            response.StatusCode = 405;
            response.StatusDescription = "Method Not Allowed";
            response.SuppressContent = true;
            HttpContext.Current.ApplicationInstance.CompleteRequest();
        }
    }

    void Application_EndRequest(object sender, EventArgs e)
    {
        HttpResponse response = HttpContext.Current.Response;
        foreach (string cookieName in response.Cookies.AllKeys)
        {
            HttpCookie cookie = response.Cookies[cookieName];
            if (cookie == null) continue;

            cookie.HttpOnly = true;
            cookie.Secure = HttpContext.Current.Request.IsSecureConnection;
            cookie.SameSite = SameSiteMode.Lax;
        }
    }
    void Application_Start(object sender, EventArgs e) 
    {
        
        
        
        // Code that runs on application startup
        //long gCount = 0L;
        //FileInfo fin = new FileInfo(Server.MapPath(gFile));
        //if (!fin.Exists)
        //{
        //    FileStream fs = fin.Create();
        //    fs.Close();
        //    StreamWriter sw = new StreamWriter(Server.MapPath(gFile));
        //    sw.WriteLine("0");
        //    sw.Close();
        //    sw.Dispose();
        //}

        //using (StreamReader sr = new StreamReader(Server.MapPath(gFile)))
        //{
        //    string strLine = sr.ReadLine();
        //    gCount = Convert.ToInt64(strLine);
        //    //sr.Close();
        //    //sr.Dispose();
        //}

        //Application["Guest"] = gCount;//0L;//boxing
       

    }
    
    void Application_End(object sender, EventArgs e) 
    {
        //  Code that runs on application shutdown
        //Session.Clear();
        //Session.Abandon();
        
            

    }

   
    void Application_Error(object sender, EventArgs e) 
    {



       
        
        // Code that runs when an unhandled error occurs
       // Response.Redirect("~/errorPage.html");

    }
   
    //void Session_Start(object sender, EventArgs e) 
    //{
    //    // Code that runs when a new session is started
    //    Session.Timeout =20;


    //    Application.Lock();
    //    Application["Guest"] = (long)Application["Guest"] + 1;


    //    using (StreamWriter sw = new StreamWriter(Server.MapPath(gFile)))
    //    {
    //        sw.WriteLine(Application["Guest"]);
    //    }

    //    Application.UnLock();

    //}
    

    void Session_Start(object sender, EventArgs e)
    {
        // Server-side inactivity timeout (minutes).
        Session.Timeout = 30;
    }

    void Session_End(object sender, EventArgs e) 
    {
        // Code that runs when a session ends. 
        // Note: The Session_End event is raised only when the sessionstate mode
        // is set to InProc in the Web.config file. If session mode is set to StateServer 
        // or SQLServer, the event is not raised.
        //Application.Lock();
        //Application["Live"] =  (Int32)Application["Live"] - 1;
        //Application.UnLock();

    }
       
</script>
