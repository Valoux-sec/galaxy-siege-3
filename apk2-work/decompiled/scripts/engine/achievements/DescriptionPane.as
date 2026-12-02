package engine.achievements
{
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MTextField;
   
   public class DescriptionPane extends MDisplayObjectContainer
   {
      
      public var container:MMovieClip;
      
      public var title:MTextField;
      
      private var hidding:Boolean;
      
      public function DescriptionPane()
      {
         super();
      }
      
      override public function constructor() : void
      {
         if(container)
         {
            title = container.getChildrenByName("title") as MTextField;
         }
      }
      
      public function hideText() : void
      {
         if(container)
         {
            container.stop();
         }
         hidding = true;
      }
      
      public function setDesc(param1:String = null, param2:String = null) : void
      {
         var _loc6_:MDisplayObjectContainer = null;
         var _loc3_:Array = null;
         var _loc4_:MTextField = null;
         if(!param1 && !param2)
         {
            hidding = true;
            return;
         }
         hidding = false;
         if(container)
         {
            container.resetTimeLine();
            container.play();
            _loc6_ = container;
         }
         else
         {
            _loc6_ = this;
         }
         if(title)
         {
            title.setText(param1);
         }
         if(param2)
         {
            _loc3_ = param2.split("\n");
         }
         else
         {
            _loc3_ = [];
         }
         var _loc5_:int = 1;
         while(_loc3_.length > 0)
         {
            _loc4_ = _loc6_.getChildrenByName("txt" + _loc5_) as MTextField;
            if(!_loc4_)
            {
               break;
            }
            _loc4_.setText(_loc3_.shift());
            _loc5_++;
         }
         while(_loc4_)
         {
            _loc4_ = _loc6_.getChildrenByName("txt" + _loc5_) as MTextField;
            if(_loc4_)
            {
               _loc4_.setText(null);
            }
            _loc5_++;
         }
         visible = true;
      }
      
      override public function update() : void
      {
         if(hidding)
         {
            if(container)
            {
               if(container.alpha > 0)
               {
                  container.alpha -= 0.1;
               }
            }
            else
            {
               visible = false;
            }
         }
      }
   }
}

